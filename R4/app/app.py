"""Application EVTMM : clients, catalogue, devis, factures, avoirs, reglements, PDF, roles.

Tout le calcul des montants et la numerotation sont faits PAR LA BASE (vues v_totaux_document et
v_sous_totaux_section, procedure emettre_document). L'application ne fait qu'afficher et appeler.
"""
import os
from datetime import date, timedelta
from decimal import Decimal
from functools import wraps

import pymysql
from flask import Flask, Response, abort, flash, g, redirect, render_template, request, session, url_for
from pymysql.cursors import DictCursor
from werkzeug.security import check_password_hash

import pdf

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
    database=env("DB_NAME", defaut="projet_devis_test"),
    connect_timeout=10,
)
# EBD-10 : l'application ne se connecte JAMAIS avec le super-utilisateur. Un compte SQL par role
# (crees par 07_roles_securite.sql). Mots de passe FICTIFS de ce script : en production, les changer
# (ALTER USER ... IDENTIFIED BY ...) et les donner ici par variables d'environnement.
COMPTES = {
    "connexion": (env("DB_USER_CONNEXION", defaut="u_connexion"), env("DB_PASSWORD_CONNEXION", defaut="Connexion_db#2026")),
    "administrateur": (env("DB_USER_ADMIN", defaut="u_admin"), env("DB_PASSWORD_ADMIN", defaut="Admin_db#2026")),
    "commercial": (env("DB_USER_COMMERCIAL", defaut="u_commercial"), env("DB_PASSWORD_COMMERCIAL", defaut="Commercial_db#2026")),
    "comptable": (env("DB_USER_COMPTABLE", defaut="u_comptable"), env("DB_PASSWORD_COMPTABLE", defaut="Comptable_db#2026")),
}
# RG-19 : qui fait quoi
ADMIN, COMMERCIAL, COMPTABLE = "administrateur", "commercial", "comptable"
R_DEVIS = (ADMIN, COMMERCIAL)        # devis : creer, modifier, emettre, dupliquer
R_FACTURES = (ADMIN, COMPTABLE)      # factures, avoirs, reglements
R_CLIENTS = (ADMIN, COMMERCIAL)      # creer / modifier un client
R_ADMIN = (ADMIN,)                   # catalogue, parametres, journal
MODES = ["especes", "virement", "cheque", "mobile_money"]
UNITES = ["U", "ml", "m2", "RQ", "FF", "kg", "h", "j"]


# --------------------------------------------------------------------------- base de donnees
def db():
    """Connexion avec le compte SQL du role de l'utilisateur connecte (compte de connexion sinon)."""
    if "db" not in g:
        user, password = COMPTES[session.get("role") or "connexion"]
        g.db = pymysql.connect(charset="utf8mb4", cursorclass=DictCursor, autocommit=True,
                               user=user, password=password, **CONFIG)
        if session.get("uid"):
            with g.db.cursor() as c:
                # le journal d'audit (RG-20) a besoin de savoir QUI agit, pour chaque connexion
                c.execute("SET @id_utilisateur = %s", (session["uid"],))
    return g.db


@app.teardown_appcontext
def fermer(_exc):
    d = g.pop("db", None)
    if d is not None:
        d.close()


def rows(sql, args=None):
    with db().cursor() as c:
        c.execute(sql, args)
        r = c.fetchall()
        while c.nextset():   # un CALL renvoie un resultat de plus : on le vide
            pass
        return r


def one(sql, args=None):
    r = rows(sql, args)
    return r[0] if r else None


def run(sql, args=None):
    with db().cursor() as c:
        c.execute(sql, args)
        while c.nextset():
            pass
        return c.lastrowid


def appeler(procedure, *args):
    """CALL procedure(args..., @sortie) et renvoie @sortie (procedures a parametre OUT du script 09)."""
    run(f"CALL {procedure}({', '.join(['%s'] * len(args) + ['@sortie'])})", args)
    return one("SELECT @sortie AS v")["v"]


def message_erreur(e):
    return e.args[1] if len(e.args) > 1 else str(e)


@app.errorhandler(pymysql.MySQLError)
def erreur_base(e):
    # filet de securite : une erreur de la base (trigger, contrainte) s'affiche proprement
    if request.method != "POST":
        # sur un simple affichage, on ne redirige pas (sinon une page refusee renverrait vers elle-meme en boucle)
        return render_template("erreur.html", titre="Refuse par la base", texte=message_erreur(e)), 403
    flash("Refuse par la base : " + message_erreur(e), "err")
    return redirect(request.referrer or url_for("accueil"))


@app.template_filter("fcfa")
def fcfa(n):
    if n is None:
        return ""
    return f"{int(Decimal(n)):,}".replace(",", "\u202f")


def exige(*roles):
    """Reserve une action (requete POST) aux roles indiques ; la base refuse aussi (GRANT)."""
    def deco(f):
        @wraps(f)
        def verifie(*a, **k):
            if request.method == "POST" and session.get("role") not in roles:
                flash("Action reservee au role : " + " ou ".join(roles) + ".", "err")
                return redirect(request.referrer or url_for("accueil"))
            return f(*a, **k)
        return verifie
    return deco


def reserve(*roles):
    """Reserve une page entiere aux roles indiques."""
    def deco(f):
        @wraps(f)
        def verifie(*a, **k):
            if session.get("role") not in roles:
                flash("Page reservee au role : " + " ou ".join(roles) + ".", "err")
                return redirect(url_for("accueil"))
            return f(*a, **k)
        return verifie
    return deco


@app.context_processor
def droits():
    role = session.get("role")
    return dict(role=role, peut_devis=role in R_DEVIS, peut_factures=role in R_FACTURES,
                peut_clients=role in R_CLIENTS, est_admin=role == ADMIN)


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
        rows("CALL chercher_utilisateur(%s)", ("",))
        return {"application": "ok", "base": "ok"}
    except pymysql.MySQLError as e:
        return {"application": "ok", "base": "injoignable", "detail": message_erreur(e)}, 503


# --------------------------------------------------------------------------- connexion (EF-14)
@app.before_request
def connexion_obligatoire():
    if request.endpoint in (None, "static", "sante", "connexion"):
        return
    if not session.get("uid") or session.get("role") not in (ADMIN, COMMERCIAL, COMPTABLE):
        session.clear()   # session absente, ou ancienne session sans role (version precedente de l'appli)
        return redirect(url_for("connexion", suite=request.full_path))


@app.route("/connexion", methods=["GET", "POST"])
def connexion():
    if request.method == "POST":
        nom = request.form.get("nom", "").strip()
        # seul le compte SQL de connexion est utilise ici : il ne peut qu'appeler chercher_utilisateur
        u = one("CALL chercher_utilisateur(%s)", (nom,))
        if u and check_password_hash(u["mot_de_passe_hash"], request.form.get("mot_de_passe", "")):
            session.clear()
            session.update(uid=u["id_utilisateur"], nom=u["nom_utilisateur"], role=u["role"])
            d = g.pop("db", None)
            if d is not None:
                d.close()
            suite = request.args.get("suite", "")
            return redirect(suite if suite.startswith("/") and not suite.startswith("//") else url_for("accueil"))
        flash("Identifiant ou mot de passe incorrect.", "err")
    return render_template("connexion.html")


@app.post("/deconnexion")
def deconnexion():
    session.clear()
    flash("Vous etes deconnecte.", "ok")
    return redirect(url_for("connexion"))


@app.route("/")
def accueil():
    return redirect(url_for("factures_liste" if session.get("role") == COMPTABLE else "devis_liste"))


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
@exige(*R_CLIENTS)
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
@exige(*R_CLIENTS)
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
@exige(*R_CLIENTS)
def client_archiver(code):
    run("UPDATE client SET archive=TRUE WHERE code=%s", (code,))
    flash("Client archive : il n'apparait plus dans les nouveaux devis.", "ok")
    return redirect(url_for("clients"))


@app.post("/clients/<int:code>/restaurer")
@exige(*R_CLIENTS)
def client_restaurer(code):
    run("UPDATE client SET archive=FALSE WHERE code=%s", (code,))
    flash("Client restaure.", "ok")
    return redirect(url_for("clients", archives=1))


@app.post("/clients/<int:code>/adresses")
@exige(*R_CLIENTS)
def adresse_ajouter(code):
    f = request.form
    run("INSERT INTO adresse_client(quartier, ville, adresse_complet, type_adresse, boite_postale, code)"
        " VALUES (%s,%s,%s,%s,%s,%s)",
        (vide(f.get("quartier")), f["ville"].strip(), f["adresse_complet"].strip(), f["type_adresse"], vide(f.get("boite_postale")), code))
    flash("Adresse ajoutee.", "ok")
    return redirect(url_for("client_modifier", code=code))


@app.post("/clients/<int:code>/adresses/<int:id_ad>/supprimer")
@exige(*R_ADMIN)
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
@exige(*R_ADMIN)
def article_nouveau():
    return article_form(None, True)


@app.route("/articles/<ref>", methods=["GET", "POST"])
@exige(*R_ADMIN)
def article_modifier(ref):
    return article_form(ref, False)


@app.post("/articles/<ref>/supprimer")
@exige(*R_ADMIN)
def article_supprimer(ref):
    try:
        run("DELETE FROM article WHERE ref=%s", (ref,))
        flash("Article supprime.", "ok")
    except pymysql.MySQLError as e:
        flash("Suppression refusee (article deja utilise dans un document) : " + message_erreur(e), "err")
    return redirect(url_for("articles"))


# --------------------------------------------------------------------------- familles d'articles
@app.route("/familles", methods=["GET", "POST"])
@exige(*R_ADMIN)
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
@exige(*R_ADMIN)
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
@exige(*R_ADMIN)
def prestation_nouvelle():
    return prestation_form(None)


@app.route("/prestations/<int:id_servise>", methods=["GET", "POST"])
@exige(*R_ADMIN)
def prestation_modifier(id_servise):
    return prestation_form(id_servise)


@app.post("/prestations/<int:id_servise>/supprimer")
@exige(*R_ADMIN)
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
    run("CALL expirer_devis()")   # EF-09 : les devis dont la validite est passee deviennent « expire »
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
@reserve(*R_DEVIS)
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


# --------------------------------------------------------------------------- factures et avoirs : liste
@app.get("/factures")
@reserve(*R_FACTURES)
def factures_liste():
    q = request.args.get("q", "").strip()
    statut = request.args.get("statut", "")
    type_doc = request.args.get("type", "")
    sql = ("SELECT d.iddoc, d.num, d.type_doc, d.statut, d.datecreation, d.date_emission, c.nom AS client, t.ttc,"
           " r.reste_a_payer, f.date_echeance FROM document d JOIN client c USING(code)"
           " JOIN v_totaux_document t ON t.iddoc=d.iddoc JOIN facture f ON f.iddoc=d.iddoc"
           " LEFT JOIN v_reste_a_payer r ON r.iddoc=d.iddoc WHERE d.type_doc IN ('FACTURE','AVOIR')")
    args = []
    if q:
        sql += " AND (c.nom LIKE %s OR d.num LIKE %s)"
        args += [f"%{q}%"] * 2
    if statut:
        sql += " AND d.statut=%s"
        args.append(statut)
    if type_doc in ("FACTURE", "AVOIR"):
        sql += " AND d.type_doc=%s"
        args.append(type_doc)
    return render_template("factures_liste.html", liste=rows(sql + " ORDER BY d.datecreation DESC, d.iddoc DESC", args),
                           q=q, statut=statut, type_doc=type_doc)


# --------------------------------------------------------------------------- fiche d'un document
TITRES = {"DEVIS": "Devis", "FACTURE": "Facture", "AVOIR": "Facture d'avoir"}


def charger_document(iddoc):
    d = one("SELECT d.*, v.date_validite, f.date_echeance, f.id_devis, f.id_facture_origine, f.motif_avoir,"
            " dv.num AS num_devis, fo.num AS num_origine, c.nom AS client, c.num_tel, c.type_client, c.niu AS niu_client"
            " FROM document d JOIN client c ON c.code=d.code"
            " LEFT JOIN devis v ON v.iddoc=d.iddoc LEFT JOIN facture f ON f.iddoc=d.iddoc"
            " LEFT JOIN document dv ON dv.iddoc=f.id_devis LEFT JOIN document fo ON fo.iddoc=f.id_facture_origine"
            " WHERE d.iddoc=%s", (iddoc,)) or abort(404)
    t = one("SELECT * FROM v_totaux_document WHERE iddoc=%s", (iddoc,))
    taux = one("SELECT taux FROM tva WHERE idvtva=%s", (d["idvtva"],))["taux"]
    sections = rows("SELECT s.*, st.sous_total_ht FROM section s JOIN v_sous_totaux_section st USING(id_section)"
                    " WHERE s.iddoc=%s ORDER BY s.num_section", (iddoc,))
    for s in sections:
        s["lignes"] = rows("SELECT l.*, a.nom, a.designation, a.unite, ROUND(l.quantite*l.prix_unitaire) AS total"
                           " FROM ligne_document l JOIN article a USING(ref) WHERE l.id_section=%s"
                           " ORDER BY l.num_ligne, l.id_ligne_document", (s["id_section"],))
        s["mo"] = rows("SELECT m.*, v.designation, ROUND(m.nombre_de_main_doeuvre*m.nombre_de_jour*m.prix_journalier) AS total"
                       " FROM ligne_main_doeuvre m JOIN servises v USING(id_servise) WHERE m.id_section=%s"
                       " ORDER BY m.num_ligne, m.id_main_doeuvre", (s["id_section"],))
    # EF-06 : montant TTC en lettres, calcule par la base (fonction montant_en_lettres du script 09)
    lettres = one("SELECT montant_en_lettres(%s) AS l", (t["ttc"],))["l"]
    return d, t, taux, sections, lettres


def roles_du_type(type_doc):
    return R_DEVIS if type_doc == "DEVIS" else R_FACTURES


def afficher(iddoc):
    d, t, taux, sections, lettres = charger_document(iddoc)
    peut = session.get("role") in roles_du_type(d["type_doc"])
    ctx = dict(d=d, t=t, taux=taux, sections=sections, lettres=lettres, titre_type=TITRES[d["type_doc"]],
               peut=peut, editable=peut and d["statut"] == "brouillon", reglements=[], reste=None, lies=[])
    if ctx["editable"]:
        ctx.update(adresses=rows("SELECT * FROM adresse_client WHERE code=%s ORDER BY id_ad", (d["code"],)),
                   articles=rows("SELECT ref, nom, prix_unitaire_ht, unite FROM article ORDER BY nom"),
                   services=rows("SELECT id_servise, designation, prix_journalier FROM servises ORDER BY designation"))
    if d["type_doc"] == "DEVIS":
        ctx["lies"] = rows("SELECT d.iddoc, d.num, d.statut FROM facture f JOIN document d ON d.iddoc=f.iddoc"
                           " WHERE f.id_devis=%s ORDER BY d.iddoc", (iddoc,))
    elif d["type_doc"] == "FACTURE":
        ctx["lies"] = rows("SELECT d.iddoc, d.num, d.statut, t.ttc FROM facture f JOIN document d ON d.iddoc=f.iddoc"
                           " JOIN v_totaux_document t ON t.iddoc=d.iddoc WHERE f.id_facture_origine=%s ORDER BY d.iddoc", (iddoc,))
        if d["statut"] != "brouillon":
            ctx["reglements"] = rows("SELECT r.*, u.nom_utilisateur FROM reglement r"
                                     " LEFT JOIN utilisateur u USING(id_utilisateur) WHERE r.iddoc=%s"
                                     " ORDER BY r.date_reglement, r.id_reglement", (iddoc,)) if session.get("role") == ADMIN else \
                rows("SELECT r.* FROM reglement r WHERE r.iddoc=%s ORDER BY r.date_reglement, r.id_reglement", (iddoc,))
            ctx["reste"] = one("SELECT * FROM v_reste_a_payer WHERE iddoc=%s", (iddoc,))
    return render_template("document_fiche.html", modes=MODES, aujourdhui=date.today(), **ctx)


@app.get("/devis/<int:iddoc>")
def devis_voir(iddoc):
    d = one("SELECT type_doc FROM document WHERE iddoc=%s", (iddoc,)) or abort(404)
    if d["type_doc"] != "DEVIS":
        return redirect(url_for("facture_voir", iddoc=iddoc))
    return afficher(iddoc)


@app.get("/factures/<int:iddoc>")
@reserve(*R_FACTURES)
def facture_voir(iddoc):
    d = one("SELECT type_doc FROM document WHERE iddoc=%s", (iddoc,)) or abort(404)
    if d["type_doc"] == "DEVIS":
        return redirect(url_for("devis_voir", iddoc=iddoc))
    return afficher(iddoc)


def retour(iddoc):
    d = one("SELECT type_doc FROM document WHERE iddoc=%s", (iddoc,))
    if d and d["type_doc"] != "DEVIS":
        return redirect(url_for("facture_voir", iddoc=iddoc))
    return redirect(url_for("devis_voir", iddoc=iddoc))


def modifiable(iddoc):
    """Brouillon ET role autorise pour ce type de document ; sinon message et refus."""
    d = one("SELECT type_doc, statut FROM document WHERE iddoc=%s", (iddoc,)) or abort(404)
    if session.get("role") not in roles_du_type(d["type_doc"]):
        flash("Action reservee au role : " + " ou ".join(roles_du_type(d["type_doc"])) + ".", "err")
        return False
    if d["statut"] != "brouillon":
        flash("Ce document est emis : il n'est plus modifiable.", "err")
        return False
    return True


# --------------------------------------------------------------------------- modification d'un brouillon
@app.post("/documents/<int:iddoc>/entete")
def document_entete(iddoc):
    if not modifiable(iddoc):
        return retour(iddoc)
    f = request.form
    exonere = f.get("exonere") == "1"
    run("UPDATE document SET remise_pct=%s, remise_montant=%s, exonere=%s, motif_exoneration=%s,"
        " id_ad_facturation=%s, id_ad_lieu_execution=%s WHERE iddoc=%s",
        (Decimal(f.get("remise_pct") or 0), to_int(f.get("remise_montant")), exonere,
         vide(f.get("motif_exoneration")) if exonere else None,
         to_int(f["id_ad_facturation"]), to_int(f.get("id_ad_lieu_execution")) or None, iddoc))
    if f.get("date_validite"):
        run("UPDATE devis SET date_validite=%s WHERE iddoc=%s", (f["date_validite"], iddoc))
    if f.get("date_echeance"):
        run("UPDATE facture SET date_echeance=%s WHERE iddoc=%s", (f["date_echeance"], iddoc))
    flash("En-tete enregistre.", "ok")
    return retour(iddoc)


@app.post("/documents/<int:iddoc>/sections")
def section_ajouter(iddoc):
    if modifiable(iddoc):
        n = one("SELECT COALESCE(MAX(num_section),0)+1 AS n FROM section WHERE iddoc=%s", (iddoc,))["n"]
        run("INSERT INTO section(num_section, nom_section, iddoc) VALUES (%s,%s,%s)",
            (n, request.form["nom_section"].strip() or f"Partie {n}", iddoc))
    return retour(iddoc)


@app.post("/documents/<int:iddoc>/sections/<int:id_section>/supprimer")
def section_supprimer(iddoc, id_section):
    if modifiable(iddoc):
        run("DELETE FROM section WHERE id_section=%s AND iddoc=%s", (id_section, iddoc))
    return retour(iddoc)


@app.post("/documents/<int:iddoc>/sections/<int:id_section>/lignes")
def ligne_ajouter(iddoc, id_section):
    if modifiable(iddoc):
        f = request.form
        art = one("SELECT prix_unitaire_ht FROM article WHERE ref=%s", (f["ref"],)) or abort(400)
        prix = to_int(f.get("prix_unitaire")) or art["prix_unitaire_ht"]
        run("INSERT INTO ligne_document(quantite, prix_unitaire, id_section, ref)"
            " SELECT %s,%s,id_section,%s FROM section WHERE id_section=%s AND iddoc=%s",
            (Decimal(f["quantite"]), prix, f["ref"], id_section, iddoc))
    return retour(iddoc)


@app.post("/documents/<int:iddoc>/lignes/<int:id_ligne>")
def ligne_modifier(iddoc, id_ligne):
    if modifiable(iddoc):
        f = request.form
        if f.get("action") == "supprimer":
            run("DELETE FROM ligne_document WHERE id_ligne_document=%s", (id_ligne,))
        else:
            run("UPDATE ligne_document SET quantite=%s, prix_unitaire=%s WHERE id_ligne_document=%s",
                (Decimal(f["quantite"]), to_int(f["prix_unitaire"]), id_ligne))
    return retour(iddoc)


@app.post("/documents/<int:iddoc>/sections/<int:id_section>/mo")
def mo_ajouter(iddoc, id_section):
    if modifiable(iddoc):
        f = request.form
        srv = one("SELECT prix_journalier FROM servises WHERE id_servise=%s", (to_int(f["id_servise"]),)) or abort(400)
        prix = to_int(f.get("prix_journalier")) or srv["prix_journalier"]
        run("INSERT INTO ligne_main_doeuvre(nombre_de_main_doeuvre, nombre_de_jour, prix_journalier, id_section, id_servise)"
            " SELECT %s,%s,%s,id_section,%s FROM section WHERE id_section=%s AND iddoc=%s",
            (to_int(f["nombre_de_main_doeuvre"]), Decimal(f["nombre_de_jour"]), prix, to_int(f["id_servise"]), id_section, iddoc))
    return retour(iddoc)


@app.post("/documents/<int:iddoc>/mo/<int:id_mo>")
def mo_modifier(iddoc, id_mo):
    if modifiable(iddoc):
        f = request.form
        if f.get("action") == "supprimer":
            run("DELETE FROM ligne_main_doeuvre WHERE id_main_doeuvre=%s", (id_mo,))
        else:
            run("UPDATE ligne_main_doeuvre SET nombre_de_main_doeuvre=%s, nombre_de_jour=%s, prix_journalier=%s"
                " WHERE id_main_doeuvre=%s",
                (to_int(f["nombre_de_main_doeuvre"]), Decimal(f["nombre_de_jour"]), to_int(f["prix_journalier"]), id_mo))
    return retour(iddoc)


# --------------------------------------------------------------------------- emission, statut, suppression
@app.post("/documents/<int:iddoc>/emettre")
def document_emettre(iddoc):
    d = one("SELECT type_doc FROM document WHERE iddoc=%s", (iddoc,)) or abort(404)
    if session.get("role") not in roles_du_type(d["type_doc"]):
        flash("Emission refusee : action reservee au role " + " ou ".join(roles_du_type(d["type_doc"])) + ".", "err")
        return retour(iddoc)
    # numerotation sans trou : tout est dans la procedure stockee (transaction + verrou sur le compteur).
    # Le commercial n'a le droit d'executer que emettre_devis, le comptable que emettre_facture (GRANT).
    try:
        run("CALL emettre_devis(%s)" if d["type_doc"] == "DEVIS" else "CALL emettre_facture(%s)", (iddoc,))
        num = one("SELECT num FROM document WHERE iddoc=%s", (iddoc,))["num"]
        flash({"DEVIS": "Devis emis", "FACTURE": "Facture emise", "AVOIR": "Avoir emis"}[d["type_doc"]]
              + f" sous le numero {num}.", "ok")
    except pymysql.MySQLError as e:
        flash("Emission refusee : " + message_erreur(e), "err")
    return retour(iddoc)


@app.post("/devis/<int:iddoc>/statut")
@exige(*R_DEVIS)
def devis_statut(iddoc):
    nouveau = request.form["statut"]
    if nouveau in ("accepte", "refuse", "expire"):
        run("UPDATE document SET statut=%s WHERE iddoc=%s AND type_doc='DEVIS' AND statut='envoye'", (nouveau, iddoc))
    return retour(iddoc)


@app.post("/documents/<int:iddoc>/supprimer")
def document_supprimer(iddoc):
    if modifiable(iddoc):
        type_doc = one("SELECT type_doc FROM document WHERE iddoc=%s", (iddoc,))["type_doc"]
        try:
            run("DELETE FROM document WHERE iddoc=%s", (iddoc,))
            flash("Brouillon supprime.", "ok")
            return redirect(url_for("devis_liste" if type_doc == "DEVIS" else "factures_liste"))
        except pymysql.MySQLError as e:
            flash("Suppression refusee : " + message_erreur(e), "err")
    return retour(iddoc)


# --------------------------------------------------------------------------- duplication, facturation, avoir
@app.post("/devis/<int:iddoc>/dupliquer")
@exige(*R_DEVIS)
def devis_dupliquer(iddoc):
    try:
        nouveau = appeler("dupliquer_devis", iddoc)
        flash("Devis duplique : nouveau brouillon.", "ok")
        return redirect(url_for("devis_voir", iddoc=nouveau))
    except pymysql.MySQLError as e:
        flash("Duplication refusee : " + message_erreur(e), "err")
        return retour(iddoc)


@app.post("/devis/<int:iddoc>/facturer")
@exige(*R_FACTURES)
def devis_facturer(iddoc):
    try:
        facture = appeler("convertir_devis_en_facture", iddoc)
        flash("Facture creee a partir du devis (brouillon a verifier puis emettre).", "ok")
        return redirect(url_for("facture_voir", iddoc=facture))
    except pymysql.MySQLError as e:
        flash("Conversion refusee : " + message_erreur(e), "err")
        return retour(iddoc)


@app.post("/factures/<int:iddoc>/avoir")
@exige(*R_FACTURES)
def facture_avoir(iddoc):
    try:
        avoir = appeler("creer_avoir", iddoc, request.form.get("motif", "").strip())
        flash("Avoir cree (brouillon) : ajustez les quantites si l'avoir est partiel, puis emettez-le.", "ok")
        return redirect(url_for("facture_voir", iddoc=avoir))
    except pymysql.MySQLError as e:
        flash("Avoir refuse : " + message_erreur(e), "err")
        return retour(iddoc)


# --------------------------------------------------------------------------- reglements (EF-12)
@app.post("/factures/<int:iddoc>/reglements")
@exige(*R_FACTURES)
def reglement_ajouter(iddoc):
    f = request.form
    mode = f.get("mode_reglement")
    if mode not in MODES:
        flash("Mode de reglement inconnu.", "err")
        return retour(iddoc)
    try:
        run("INSERT INTO reglement(date_reglement, montant, reference_reglement, mode_reglement, iddoc, id_utilisateur)"
            " VALUES (%s,%s,%s,%s,%s,%s)",
            (f.get("date_reglement") or date.today(), to_int(f.get("montant")), vide(f.get("reference_reglement")),
             mode, iddoc, session["uid"]))
        flash("Reglement enregistre.", "ok")
    except pymysql.MySQLError as e:
        flash("Reglement refuse : " + message_erreur(e), "err")
    return retour(iddoc)


# --------------------------------------------------------------------------- PDF (EF-08)
@app.get("/documents/<int:iddoc>/pdf")
def document_pdf(iddoc):
    d, t, taux, sections, lettres = charger_document(iddoc)
    if d["type_doc"] != "DEVIS" and session.get("role") not in R_FACTURES:
        abort(403)
    ent = one("SELECT * FROM entreprise WHERE code=1")
    adr = one("SELECT * FROM adresse_client WHERE id_ad=%s", (d["id_ad_facturation"],))
    lieu = one("SELECT * FROM adresse_client WHERE id_ad=%s", (d["id_ad_lieu_execution"],)) if d["id_ad_lieu_execution"] else None
    contenu = pdf.generer(d, t, taux, sections, lettres, ent, adr, lieu,
                          os.path.join(app.static_folder, "identite"))
    nom = (d["num"] or f"{d['type_doc'].lower()}-brouillon-{iddoc}") + ".pdf"
    return Response(contenu, mimetype="application/pdf",
                    headers={"Content-Disposition": f'inline; filename="{nom}"'})


# --------------------------------------------------------------------------- parametres de l'entreprise (OS1)
CHAMPS_ENTREPRISE = [
    ("raison_social", "Raison sociale"), ("sigle", "Sigle"), ("forme_juridique", "Forme juridique"),
    ("capital", "Capital (FCFA)"), ("activite", "Activité"), ("slogan", "Slogan"),
    ("quartier", "Quartier"), ("ville", "Ville"), ("boite_postale", "Boîte postale"),
    ("telephone", "Téléphone"), ("telephone_2", "Téléphone 2"), ("email", "E-mail"), ("site_web", "Site web"),
    ("niu", "NIU"), ("rccm", "RCCM"), ("banque", "Banque"), ("rib", "RIB"), ("mobile_money", "Mobile Money"),
    ("nom_signataire", "Nom du signataire"), ("fonction_signataire", "Fonction du signataire"),
    ("logo", "Fichier du logo"), ("cachet", "Fichier du cachet"), ("signature", "Fichier de la signature"),
    ("condition_general", "Conditions générales"),
]


@app.route("/entreprise", methods=["GET", "POST"])
@reserve(*R_ADMIN)
def entreprise():
    if request.method == "POST":
        colonnes = [c for c, _ in CHAMPS_ENTREPRISE]   # liste fixe : aucun nom de colonne ne vient du formulaire
        run("UPDATE entreprise SET " + ", ".join(f"{c}=%s" for c in colonnes) + " WHERE code=1",
            [vide(request.form.get(c)) for c in colonnes])
        flash("Parametres de l'entreprise enregistres.", "ok")
        return redirect(url_for("entreprise"))
    return render_template("entreprise.html", e=one("SELECT * FROM entreprise WHERE code=1"), champs=CHAMPS_ENTREPRISE)


# --------------------------------------------------------------------------- journal d'audit (EF-17)
@app.get("/journal")
@reserve(*R_ADMIN)
def journal():
    return render_template("journal.html", liste=rows(
        "SELECT j.*, u.nom_utilisateur FROM journal_audit j LEFT JOIN utilisateur u USING(id_utilisateur)"
        " ORDER BY j.id_journal_audit DESC LIMIT 300"))


if __name__ == "__main__":
    # serveur de developpement ; pour une vraie utilisation : python serveur.py
    app.run(host="127.0.0.1", port=int(os.environ.get("PORT", "5000")), debug=False)
