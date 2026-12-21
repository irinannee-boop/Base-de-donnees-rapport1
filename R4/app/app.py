"""Application EVTMM (R4) : clients, articles, devis, totaux en direct, numerotation sans trou.

Tout le calcul des montants et la numerotation sont faits PAR LA BASE (vues v_totaux_document et
v_sous_totaux_section, procedure emettre_document). L'application ne fait qu'afficher et appeler.
"""
import os
from datetime import date, timedelta
from decimal import Decimal

import pymysql
from flask import Flask, abort, flash, g, redirect, render_template, request, session, url_for
from pymysql.cursors import DictCursor

app = Flask(__name__)
app.secret_key = os.environ.get("SECRET_KEY", "evtmm-dev-seulement")


def env(*noms, defaut=""):
    """Premiere variable d'environnement definie parmi `noms` (DB_* en local, MYSQL* chez l'hebergeur)."""
    for n in noms:
        v = os.environ.get(n)
        if v:
            return v
    return defaut


CONFIG = dict(
    host=env("DB_HOST", "MYSQLHOST", defaut="127.0.0.1"),
    port=int(env("DB_PORT", "MYSQLPORT", defaut="3306")),
    user=env("DB_USER", "MYSQLUSER", defaut="root"),
    password=env("DB_PASSWORD", "MYSQLPASSWORD"),
    database=env("DB_NAME", defaut="projet_devis_test"),
    connect_timeout=10,
)
UNITES = ["U", "ml", "m2", "RQ", "FF", "kg", "h", "j"]


# --------------------------------------------------------------------------- base de donnees
def db():
    if "db" not in g:
        g.db = pymysql.connect(charset="utf8mb4", cursorclass=DictCursor, autocommit=True, **CONFIG)
        with g.db.cursor() as c:
            # le journal d'audit (RG-20) a besoin de savoir QUI agit, pour chaque connexion
            c.execute("SET @id_utilisateur = %s", (session.get("uid", 1),))
    return g.db


@app.teardown_appcontext
def fermer(_exc):
    d = g.pop("db", None)
    if d is not None:
        d.close()


def rows(sql, args=None):
    with db().cursor() as c:
        c.execute(sql, args)
        return c.fetchall()


def one(sql, args=None):
    r = rows(sql, args)
    return r[0] if r else None


def run(sql, args=None):
    with db().cursor() as c:
        c.execute(sql, args)
        return c.lastrowid


def message_erreur(e):
    return e.args[1] if len(e.args) > 1 else str(e)


@app.errorhandler(pymysql.MySQLError)
def erreur_base(e):
    # filet de securite : une erreur de la base (trigger, contrainte) s'affiche proprement
    flash("Refuse par la base : " + message_erreur(e), "err")
    return redirect(request.referrer or url_for("clients"))


@app.template_filter("fcfa")
def fcfa(n):
    if n is None:
        return ""
    return f"{int(Decimal(n)):,}".replace(",", "\u202f")


@app.template_filter("qte")
def qte(n):
    n = Decimal(n)
    return str(int(n)) if n == n.to_integral() else f"{n:f}"


@app.errorhandler(404)
def introuvable(_e):
    return render_template("erreur.html", titre="Page introuvable",
                           texte="Cette page ou cet enregistrement n'existe pas."), 404


@app.errorhandler(500)
def erreur_interne(_e):
    return render_template("erreur.html", titre="Erreur",
                           texte="Une erreur inattendue s'est produite. Le detail est dans le terminal du serveur."), 500


@app.get("/sante")
def sante():
    # utilise par l'hebergeur (et par vous) pour verifier que l'appli ET la base repondent
    try:
        n = one("SELECT COUNT(*) AS n FROM document")["n"]
        return {"application": "ok", "base": "ok", "documents": n}
    except pymysql.MySQLError as e:
        return {"application": "ok", "base": "injoignable", "detail": message_erreur(e)}, 503


@app.before_request
def utilisateur_courant():
    if request.endpoint in ("static", "sante"):
        return
    g.utilisateurs = rows("SELECT id_utilisateur, nom_utilisateur, role FROM utilisateur ORDER BY id_utilisateur")
    session.setdefault("uid", g.utilisateurs[0]["id_utilisateur"] if g.utilisateurs else 1)
    g.uid = session["uid"]


@app.post("/utilisateur")
def choisir_utilisateur():
    session["uid"] = int(request.form["uid"])
    return redirect(request.referrer or url_for("clients"))


@app.route("/")
def accueil():
    return redirect(url_for("devis_liste"))


def to_int(v, defaut=0):
    try:
        return int(v)
    except (TypeError, ValueError):
        return defaut


def vide(v):
    v = (v or "").strip()
    return v or None


# --------------------------------------------------------------------------- clients
@app.get("/clients")
def clients():
    q = request.args.get("q", "").strip()
    archives = request.args.get("archives") == "1"
    sql = "SELECT * FROM client WHERE archive = %s"
    args = [archives]
    if q:
        sql += " AND (nom LIKE %s OR num_tel LIKE %s OR niu LIKE %s)"
        args += [f"%{q}%"] * 3
    return render_template("clients.html", liste=rows(sql + " ORDER BY nom", args), q=q, archives=archives)


@app.route("/clients/nouveau", methods=["GET", "POST"])
def client_nouveau():
    if request.method == "POST":
        f = request.form
        try:
            db().begin()
            code = run("INSERT INTO client(nom, num_tel, type_client, niu) VALUES (%s,%s,%s,%s)",
                       (f["nom"].strip(), f["num_tel"].strip(), f["type_client"], vide(f.get("niu"))))
            run("INSERT INTO adresse_client(quartier, ville, adresse_complet, type_adresse, boite_postale, code)"
                " VALUES (%s,%s,%s,'facturation',%s,%s)",
                (vide(f.get("quartier")), f["ville"].strip(), f["adresse_complet"].strip(), vide(f.get("boite_postale")), code))
            db().commit()
        except pymysql.MySQLError as e:
            db().rollback()
            flash("Refuse par la base : " + message_erreur(e), "err")
            return render_template("client_form.html", c=f, nouveau=True)
        flash("Client cree.", "ok")
        return redirect(url_for("client_modifier", code=code))
    return render_template("client_form.html", c={"type_client": "physique"}, nouveau=True)


@app.route("/clients/<int:code>", methods=["GET", "POST"])
def client_modifier(code):
    c = one("SELECT * FROM client WHERE code=%s", (code,)) or abort(404)
    if request.method == "POST":
        f = request.form
        try:
            run("UPDATE client SET nom=%s, num_tel=%s, type_client=%s, niu=%s WHERE code=%s",
                (f["nom"].strip(), f["num_tel"].strip(), f["type_client"], vide(f.get("niu")), code))
            flash("Client enregistre.", "ok")
            return redirect(url_for("client_modifier", code=code))
        except pymysql.MySQLError as e:
            flash("Refuse par la base : " + message_erreur(e), "err")
            c = {**c, **f}
    return render_template("client_form.html", c=c, nouveau=False,
                           adresses=rows("SELECT * FROM adresse_client WHERE code=%s ORDER BY id_ad", (code,)),
                           nb_devis=one("SELECT COUNT(*) n FROM document WHERE code=%s", (code,))["n"])


@app.post("/clients/<int:code>/archiver")
def client_archiver(code):
    run("UPDATE client SET archive=TRUE WHERE code=%s", (code,))
    flash("Client archive : il n'apparait plus dans les nouveaux devis.", "ok")
    return redirect(url_for("clients"))


@app.post("/clients/<int:code>/restaurer")
def client_restaurer(code):
    run("UPDATE client SET archive=FALSE WHERE code=%s", (code,))
    flash("Client restaure.", "ok")
    return redirect(url_for("clients", archives=1))


@app.post("/clients/<int:code>/adresses")
def adresse_ajouter(code):
    f = request.form
    run("INSERT INTO adresse_client(quartier, ville, adresse_complet, type_adresse, boite_postale, code)"
        " VALUES (%s,%s,%s,%s,%s,%s)",
        (vide(f.get("quartier")), f["ville"].strip(), f["adresse_complet"].strip(), f["type_adresse"], vide(f.get("boite_postale")), code))
    flash("Adresse ajoutee.", "ok")
    return redirect(url_for("client_modifier", code=code))


@app.post("/clients/<int:code>/adresses/<int:id_ad>/supprimer")
def adresse_supprimer(code, id_ad):
    run("DELETE FROM adresse_client WHERE id_ad=%s AND code=%s", (id_ad, code))
    flash("Adresse supprimee.", "ok")
    return redirect(url_for("client_modifier", code=code))


# --------------------------------------------------------------------------- articles
@app.get("/articles")
def articles():
    q = request.args.get("q", "").strip()
    fam = to_int(request.args.get("famille"))
    sql = "SELECT a.*, f.nom_famille FROM article a JOIN famille f USING(idfamille) WHERE 1=1"
    args = []
    if q:
        sql += " AND (a.ref LIKE %s OR a.nom LIKE %s OR a.designation LIKE %s)"
        args += [f"%{q}%"] * 3
    if fam:
        sql += " AND a.idfamille=%s"
        args.append(fam)
    return render_template("articles.html", liste=rows(sql + " ORDER BY f.nom_famille, a.nom", args), q=q, fam=fam,
                           familles=rows("SELECT * FROM famille ORDER BY nom_famille"))


def article_form(ref, nouveau):
    a = {} if nouveau else (one("SELECT * FROM article WHERE ref=%s", (ref,)) or abort(404))
    if request.method == "POST":
        f = request.form
        vals = (f["nom"].strip(), f["designation"].strip(), vide(f.get("description")),
                to_int(f["prix_unitaire_ht"]), f["unite"], to_int(f["idfamille"]))
        try:
            if nouveau:
                run("INSERT INTO article(ref, nom, designation, description, prix_unitaire_ht, unite, idfamille)"
                    " VALUES (%s,%s,%s,%s,%s,%s,%s)", (f["ref"].strip(),) + vals)
            else:
                run("UPDATE article SET nom=%s, designation=%s, description=%s, prix_unitaire_ht=%s, unite=%s, idfamille=%s"
                    " WHERE ref=%s", vals + (ref,))
            flash("Article enregistre.", "ok")
            return redirect(url_for("articles"))
        except pymysql.MySQLError as e:
            flash("Refuse par la base : " + message_erreur(e), "err")
            a = {**a, **f}
    return render_template("article_form.html", a=a, nouveau=nouveau, unites=UNITES,
                           familles=rows("SELECT * FROM famille ORDER BY nom_famille"))


@app.route("/articles/nouveau", methods=["GET", "POST"])
def article_nouveau():
    return article_form(None, True)


@app.route("/articles/<ref>", methods=["GET", "POST"])
def article_modifier(ref):
    return article_form(ref, False)


@app.post("/articles/<ref>/supprimer")
def article_supprimer(ref):
    try:
        run("DELETE FROM article WHERE ref=%s", (ref,))
        flash("Article supprime.", "ok")
    except pymysql.MySQLError as e:
        flash("Suppression refusee (article deja utilise dans un document) : " + message_erreur(e), "err")
    return redirect(url_for("articles"))


# --------------------------------------------------------------------------- familles d'articles
@app.route("/familles", methods=["GET", "POST"])
def familles():
    if request.method == "POST":
        nom = request.form["nom_famille"].strip()
        try:
            if request.form.get("idfamille"):
                run("UPDATE famille SET nom_famille=%s WHERE idfamille=%s", (nom, to_int(request.form["idfamille"])))
                flash("Famille renommee.", "ok")
            else:
                run("INSERT INTO famille(nom_famille) VALUES (%s)", (nom,))
                flash("Famille creee.", "ok")
        except pymysql.MySQLError as e:
            flash("Refuse par la base : " + message_erreur(e), "err")
        return redirect(url_for("familles"))
    return render_template("familles.html", liste=rows(
        "SELECT f.*, COUNT(a.ref) AS nb FROM famille f LEFT JOIN article a USING(idfamille)"
        " GROUP BY f.idfamille ORDER BY f.nom_famille"))


@app.post("/familles/<int:idfamille>/supprimer")
def famille_supprimer(idfamille):
    try:
        run("DELETE FROM famille WHERE idfamille=%s", (idfamille,))
        flash("Famille supprimee.", "ok")
    except pymysql.MySQLError as e:
        flash("Suppression refusee (des articles utilisent cette famille) : " + message_erreur(e), "err")
    return redirect(url_for("familles"))


# --------------------------------------------------------------------------- prestations (main-d'oeuvre)
@app.get("/prestations")
def prestations():
    q = request.args.get("q", "").strip()
    sql = "SELECT * FROM servises"
    args = []
    if q:
        sql += " WHERE references_ LIKE %s OR designation LIKE %s"
        args = [f"%{q}%"] * 2
    return render_template("prestations.html", liste=rows(sql + " ORDER BY designation", args), q=q)


def prestation_form(id_servise):
    p = {} if id_servise is None else (one("SELECT * FROM servises WHERE id_servise=%s", (id_servise,)) or abort(404))
    if request.method == "POST":
        f = request.form
        vals = (f["references_"].strip(), f["designation"].strip(), vide(f.get("description")), to_int(f["prix_journalier"]))
        try:
            if id_servise is None:
                run("INSERT INTO servises(references_, designation, description, prix_journalier) VALUES (%s,%s,%s,%s)", vals)
            else:
                run("UPDATE servises SET references_=%s, designation=%s, description=%s, prix_journalier=%s"
                    " WHERE id_servise=%s", vals + (id_servise,))
            flash("Prestation enregistree.", "ok")
            return redirect(url_for("prestations"))
        except pymysql.MySQLError as e:
            flash("Refuse par la base : " + message_erreur(e), "err")
            p = {**p, **f}
    return render_template("prestation_form.html", p=p, nouveau=id_servise is None)


@app.route("/prestations/nouvelle", methods=["GET", "POST"])
def prestation_nouvelle():
    return prestation_form(None)


@app.route("/prestations/<int:id_servise>", methods=["GET", "POST"])
def prestation_modifier(id_servise):
    return prestation_form(id_servise)


@app.post("/prestations/<int:id_servise>/supprimer")
def prestation_supprimer(id_servise):
    try:
        run("DELETE FROM servises WHERE id_servise=%s", (id_servise,))
        flash("Prestation supprimee.", "ok")
    except pymysql.MySQLError as e:
        flash("Suppression refusee (prestation deja utilisee dans un document) : " + message_erreur(e), "err")
    return redirect(url_for("prestations"))


# --------------------------------------------------------------------------- devis : liste et creation
@app.get("/devis")
def devis_liste():
    q = request.args.get("q", "").strip()
    statut = request.args.get("statut", "")
    sql = ("SELECT d.iddoc, d.num, d.statut, d.datecreation, c.nom AS client, t.ttc FROM document d"
           " JOIN client c USING(code) JOIN v_totaux_document t ON t.iddoc=d.iddoc WHERE d.type_doc='DEVIS'")
    args = []
    if q:
        sql += " AND (c.nom LIKE %s OR d.num LIKE %s)"
        args += [f"%{q}%"] * 2
    if statut:
        sql += " AND d.statut=%s"
        args.append(statut)
    return render_template("devis_liste.html", liste=rows(sql + " ORDER BY d.datecreation DESC, d.iddoc DESC", args),
                           q=q, statut=statut)


@app.route("/devis/nouveau", methods=["GET", "POST"])
def devis_nouveau():
    if request.method == "POST":
        code = to_int(request.form.get("code"))
        adr = one("SELECT id_ad FROM adresse_client WHERE code=%s ORDER BY (type_adresse='facturation') DESC, id_ad LIMIT 1", (code,))
        tva = one("SELECT idvtva FROM tva WHERE date_application <= CURRENT_DATE ORDER BY date_application DESC LIMIT 1")
        if not adr:
            flash("Ce client n'a pas d'adresse : ajoutez-en une d'abord.", "err")
            return redirect(url_for("client_modifier", code=code))
        db().begin()
        try:
            iddoc = run("INSERT INTO document(type_doc, statut, code, idvtva, id_ad_facturation)"
                        " VALUES ('DEVIS','brouillon',%s,%s,%s)", (code, tva["idvtva"], adr["id_ad"]))
            run("INSERT INTO devis(iddoc, date_validite) VALUES (%s,%s)", (iddoc, date.today() + timedelta(days=30)))
            run("INSERT INTO section(num_section, nom_section, iddoc) VALUES (1, 'I - Fournitures', %s)", (iddoc,))
            db().commit()
        except pymysql.MySQLError:
            db().rollback()
            raise
        return redirect(url_for("devis_voir", iddoc=iddoc))
    return render_template("devis_nouveau.html",
                           clients=rows("SELECT code, nom FROM client WHERE archive=FALSE ORDER BY nom"),
                           choisi=to_int(request.args.get("code")))


# --------------------------------------------------------------------------- devis : fiche
def charger_devis(iddoc):
    d = one("SELECT d.*, v.date_validite, c.nom AS client, c.num_tel FROM document d JOIN devis v USING(iddoc)"
            " JOIN client c ON c.code=d.code WHERE d.iddoc=%s AND d.type_doc='DEVIS'", (iddoc,)) or abort(404)
    t = one("SELECT * FROM v_totaux_document WHERE iddoc=%s", (iddoc,))
    taux = one("SELECT taux FROM tva WHERE idvtva=%s", (d["idvtva"],))["taux"]
    sections = rows("SELECT s.*, st.sous_total_ht FROM section s JOIN v_sous_totaux_section st USING(id_section)"
                    " WHERE s.iddoc=%s ORDER BY s.num_section", (iddoc,))
    for s in sections:
        s["lignes"] = rows("SELECT l.*, a.nom, a.unite, ROUND(l.quantite*l.prix_unitaire) AS total FROM ligne_document l"
                           " JOIN article a USING(ref) WHERE l.id_section=%s ORDER BY l.id_ligne_document", (s["id_section"],))
        s["mo"] = rows("SELECT m.*, v.designation, ROUND(m.nombre_de_main_doeuvre*m.nombre_de_jour*m.prix_journalier) AS total"
                       " FROM ligne_main_doeuvre m JOIN servises v USING(id_servise) WHERE m.id_section=%s ORDER BY m.id_main_doeuvre",
                       (s["id_section"],))
    return d, t, taux, sections


@app.get("/devis/<int:iddoc>")
def devis_voir(iddoc):
    d, t, taux, sections = charger_devis(iddoc)
    return render_template("devis_fiche.html", d=d, t=t, taux=taux, sections=sections,
                           editable=(d["statut"] == "brouillon"),
                           adresses=rows("SELECT * FROM adresse_client WHERE code=%s ORDER BY id_ad", (d["code"],)),
                           articles=rows("SELECT ref, nom, prix_unitaire_ht, unite FROM article ORDER BY nom"),
                           services=rows("SELECT id_servise, designation, prix_journalier FROM servises ORDER BY designation"))


def brouillon_ou_refuse(iddoc):
    d = one("SELECT statut FROM document WHERE iddoc=%s AND type_doc='DEVIS'", (iddoc,)) or abort(404)
    if d["statut"] != "brouillon":
        flash("Ce devis est emis : il n'est plus modifiable.", "err")
        return False
    return True


def retour(iddoc):
    return redirect(url_for("devis_voir", iddoc=iddoc))


@app.post("/devis/<int:iddoc>/entete")
def devis_entete(iddoc):
    if not brouillon_ou_refuse(iddoc):
        return retour(iddoc)
    f = request.form
    exonere = f.get("exonere") == "1"
    run("UPDATE document SET remise_pct=%s, remise_montant=%s, exonere=%s, motif_exoneration=%s,"
        " id_ad_facturation=%s, id_ad_lieu_execution=%s WHERE iddoc=%s",
        (Decimal(f.get("remise_pct") or 0), to_int(f.get("remise_montant")), exonere,
         vide(f.get("motif_exoneration")) if exonere else None,
         to_int(f["id_ad_facturation"]), to_int(f.get("id_ad_lieu_execution")) or None, iddoc))
    run("UPDATE devis SET date_validite=%s WHERE iddoc=%s", (f["date_validite"], iddoc))
    flash("En-tete enregistre.", "ok")
    return retour(iddoc)


@app.post("/devis/<int:iddoc>/sections")
def section_ajouter(iddoc):
    if brouillon_ou_refuse(iddoc):
        n = one("SELECT COALESCE(MAX(num_section),0)+1 AS n FROM section WHERE iddoc=%s", (iddoc,))["n"]
        run("INSERT INTO section(num_section, nom_section, iddoc) VALUES (%s,%s,%s)",
            (n, request.form["nom_section"].strip() or f"Partie {n}", iddoc))
    return retour(iddoc)


@app.post("/devis/<int:iddoc>/sections/<int:id_section>/supprimer")
def section_supprimer(iddoc, id_section):
    if brouillon_ou_refuse(iddoc):
        run("DELETE FROM section WHERE id_section=%s AND iddoc=%s", (id_section, iddoc))
    return retour(iddoc)


@app.post("/devis/<int:iddoc>/sections/<int:id_section>/lignes")
def ligne_ajouter(iddoc, id_section):
    if brouillon_ou_refuse(iddoc):
        f = request.form
        art = one("SELECT prix_unitaire_ht FROM article WHERE ref=%s", (f["ref"],)) or abort(400)
        prix = to_int(f.get("prix_unitaire")) or art["prix_unitaire_ht"]
        run("INSERT INTO ligne_document(quantite, prix_unitaire, id_section, ref)"
            " SELECT %s,%s,id_section,%s FROM section WHERE id_section=%s AND iddoc=%s",
            (Decimal(f["quantite"]), prix, f["ref"], id_section, iddoc))
    return retour(iddoc)


@app.post("/devis/<int:iddoc>/lignes/<int:id_ligne>")
def ligne_modifier(iddoc, id_ligne):
    if brouillon_ou_refuse(iddoc):
        f = request.form
        if f.get("action") == "supprimer":
            run("DELETE FROM ligne_document WHERE id_ligne_document=%s", (id_ligne,))
        else:
            run("UPDATE ligne_document SET quantite=%s, prix_unitaire=%s WHERE id_ligne_document=%s",
                (Decimal(f["quantite"]), to_int(f["prix_unitaire"]), id_ligne))
    return retour(iddoc)


@app.post("/devis/<int:iddoc>/sections/<int:id_section>/mo")
def mo_ajouter(iddoc, id_section):
    if brouillon_ou_refuse(iddoc):
        f = request.form
        srv = one("SELECT prix_journalier FROM servises WHERE id_servise=%s", (to_int(f["id_servise"]),)) or abort(400)
        prix = to_int(f.get("prix_journalier")) or srv["prix_journalier"]
        run("INSERT INTO ligne_main_doeuvre(nombre_de_main_doeuvre, nombre_de_jour, prix_journalier, id_section, id_servise)"
            " SELECT %s,%s,%s,id_section,%s FROM section WHERE id_section=%s AND iddoc=%s",
            (to_int(f["nombre_de_main_doeuvre"]), Decimal(f["nombre_de_jour"]), prix, to_int(f["id_servise"]), id_section, iddoc))
    return retour(iddoc)


@app.post("/devis/<int:iddoc>/mo/<int:id_mo>")
def mo_modifier(iddoc, id_mo):
    if brouillon_ou_refuse(iddoc):
        f = request.form
        if f.get("action") == "supprimer":
            run("DELETE FROM ligne_main_doeuvre WHERE id_main_doeuvre=%s", (id_mo,))
        else:
            run("UPDATE ligne_main_doeuvre SET nombre_de_main_doeuvre=%s, nombre_de_jour=%s, prix_journalier=%s"
                " WHERE id_main_doeuvre=%s",
                (to_int(f["nombre_de_main_doeuvre"]), Decimal(f["nombre_de_jour"]), to_int(f["prix_journalier"]), id_mo))
    return retour(iddoc)


@app.post("/devis/<int:iddoc>/emettre")
def devis_emettre(iddoc):
    # numerotation sans trou : tout est dans la procedure stockee (transaction + verrou sur le compteur)
    try:
        run("CALL emettre_document(%s)", (iddoc,))
        num = one("SELECT num FROM document WHERE iddoc=%s", (iddoc,))["num"]
        flash(f"Devis emis sous le numero {num}.", "ok")
    except pymysql.MySQLError as e:
        flash("Emission refusee : " + message_erreur(e), "err")
    return retour(iddoc)


@app.post("/devis/<int:iddoc>/statut")
def devis_statut(iddoc):
    nouveau = request.form["statut"]
    if nouveau in ("accepte", "refuse", "expire"):
        run("UPDATE document SET statut=%s WHERE iddoc=%s AND type_doc='DEVIS' AND statut='envoye'", (nouveau, iddoc))
    return retour(iddoc)


@app.post("/devis/<int:iddoc>/supprimer")
def devis_supprimer(iddoc):
    if brouillon_ou_refuse(iddoc):
        try:
            run("DELETE FROM document WHERE iddoc=%s", (iddoc,))
            flash("Brouillon supprime.", "ok")
            return redirect(url_for("devis_liste"))
        except pymysql.MySQLError as e:
            flash("Suppression refusee : " + message_erreur(e), "err")
    return retour(iddoc)


if __name__ == "__main__":
    # serveur de developpement ; pour une vraie utilisation : python serveur.py
    app.run(host="127.0.0.1", port=int(os.environ.get("PORT", "5000")), debug=False)
