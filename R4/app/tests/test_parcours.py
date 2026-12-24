"""Test automatique de l'application EVTMM (R4), sans navigateur.

    python tests\\test_parcours.py

Il utilise la meme base que l'application (variables DB_HOST, DB_PORT, DB_NAME ; comptes SQL par role du script 07).
Les verifications directes en base se font avec un compte d'administration MySQL : DB_TEST_USER ou DB_USER (root par defaut)
et DB_TEST_PASSWORD ou DB_PASSWORD (vide par defaut). Les comptes de l'application sont ceux, fictifs, du script 04.
ATTENTION : il AJOUTE des donnees de test (clients, articles, devis emis). A lancer sur une base de test ;
ensuite, rechargez la base avec  .\\lancer.ps1 -ChargerBase  pour repartir propre.
"""
import os
import re
import sys
import threading
import time
import uuid

import pymysql

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import app as A  # noqa: E402

A.app.config["TESTING"] = True
SUF = uuid.uuid4().hex[:6].upper()
resultats = []


def verif(nom, cond, detail=""):
    resultats.append(bool(cond))
    print(("OK    " if cond else "ECHEC ") + nom + (f"   [{detail}]" if detail != "" else ""))


def txt(r):
    return r.get_data(as_text=True)


def connexion_sql(user, password):
    return pymysql.connect(host=A.CONFIG["host"], port=A.CONFIG["port"], database=A.CONFIG["database"],
                           user=user, password=password, charset="utf8mb4", autocommit=True,
                           cursorclass=pymysql.cursors.DictCursor)


ROOT = connexion_sql(A.env("DB_TEST_USER", "DB_USER", defaut="root"), A.env("DB_TEST_PASSWORD", "DB_PASSWORD", defaut=""))


def sql(requete, args=None):
    with ROOT.cursor() as cur:
        cur.execute(requete, args)
        return cur.fetchall()


# comptes FICTIFS de l'application (script 04_donnees_fictives.sql)
COMPTES = {"admin": ("admin.test", "Admin#2026"), "commercial": ("commercial.test", "Commercial#2026"),
           "comptable": ("comptable.test", "Comptable#2026")}


def session_de(role):
    cl = A.app.test_client()
    nom, mdp = COMPTES[role]
    r = cl.post("/connexion", data=dict(nom=nom, mot_de_passe=mdp), follow_redirects=True)
    assert "Se déconnecter" in txt(r), f"connexion {role} impossible"
    return cl


def id_dans_url(r, motif):
    m = re.search(motif, r.request.path)
    return int(m.group(1)) if m else None


def totaux(page):
    return {k: re.search(rf'id="t-{k}">([^<]+)<', page).group(1).replace("\u202f", "")
            for k in ("ht", "remise", "net", "tva", "ttc")}


c = session_de("admin")
print(f"Base testee : {A.CONFIG['database']} sur {A.CONFIG['host']}:{A.CONFIG['port']}  (suffixe {SUF})\n")

# 0. l'application et la base repondent
r = c.get("/sante")
verif("l'application et la base repondent (/sante)", r.status_code == 200, r.get_json())
if r.status_code != 200:
    sys.exit("Base injoignable : verifiez MySQL et DB_PASSWORD.")

# 0 bis. connexion (EF-14)
anonyme = A.app.test_client()
verif("sans connexion : renvoi vers la page de connexion", "/connexion" in anonyme.get("/devis").headers.get("Location", ""))
r = anonyme.post("/connexion", data=dict(nom="admin.test", mot_de_passe="mauvais"), follow_redirects=True)
verif("mauvais mot de passe : connexion refusee", "incorrect" in txt(r))
r = anonyme.post("/connexion", data=dict(nom="inconnu", mot_de_passe="x"), follow_redirects=True)
verif("identifiant inconnu : connexion refusee", "incorrect" in txt(r))
commercial, comptable = session_de("commercial"), session_de("comptable")
verif("connexion des 3 roles (admin, commercial, comptable)", True)

# 1. toutes les pages s'ouvrent
for url in ("/devis", "/devis/nouveau", "/factures", "/clients", "/clients?archives=1", "/clients/nouveau",
            "/articles", "/articles/nouveau", "/familles", "/prestations", "/prestations/nouvelle",
            "/entreprise", "/journal"):
    verif(f"page {url}", c.get(url).status_code == 200)
verif("page inexistante -> 404", c.get("/devis/99999999").status_code == 404)

# 2. clients
nom = f"Client Test {SUF}"
r = c.post("/clients/nouveau", data=dict(nom=nom, num_tel="+237 600 00 00 00", type_client="morale", niu="",
                                         ville="Yaounde", adresse_complet="Rue test"), follow_redirects=True)
verif("CT-03 : personne morale sans NIU refusee", "Refuse par la base" in txt(r))
r = c.post("/clients/nouveau", data=dict(nom=nom, num_tel="+237 600 00 00 00", type_client="morale", niu=f"NIU-{SUF}",
                                         ville="Yaounde", adresse_complet="Rue test", quartier="Bastos"), follow_redirects=True)
code = id_dans_url(r, r"/clients/(\d+)")
verif("creation d'un client", code and "Client cree" in txt(r))
r = c.post("/clients/nouveau", data=dict(nom=nom + " bis", num_tel="1", type_client="morale", niu=f"NIU-{SUF}",
                                         ville="Yaounde", adresse_complet="Rue"), follow_redirects=True)
verif("CT-04 : NIU en double refuse (UNIQUE)", "Refuse par la base" in txt(r))
r = c.post(f"/clients/{code}", data=dict(nom=nom + " modifie", num_tel="+237 600 00 00 01", type_client="morale",
                                         niu=f"NIU-{SUF}"), follow_redirects=True)
verif("modification d'un client", "Client enregistre" in txt(r))
r = c.post(f"/clients/{code}/adresses", data=dict(type_adresse="chantier", adresse_complet="Chantier", ville="Douala"),
           follow_redirects=True)
verif("ajout d'une adresse de chantier", "Adresse ajoutee" in txt(r))
verif("recherche d'un client", nom in txt(c.get(f"/clients?q={SUF}")))

# 3. familles, articles, prestations
r = c.post("/familles", data=dict(nom_famille=f"Famille {SUF}"), follow_redirects=True)
verif("creation d'une famille", "Famille creee" in txt(r))
fam = sql("SELECT idfamille FROM famille WHERE nom_famille=%s", (f"Famille {SUF}",))[0]["idfamille"]
ref = f"TST-{SUF}"
art = dict(ref=ref, nom="Article test", designation=f"Article test {SUF}", prix_unitaire_ht="5000", unite="U", idfamille=fam)
verif("creation d'un article", "Article enregistre" in txt(c.post("/articles/nouveau", data=art, follow_redirects=True)))
r = c.post("/articles/nouveau", data={**art, "ref": ref + "B", "prix_unitaire_ht": "0"}, follow_redirects=True)
verif("CT-03 : prix a 0 refuse (CHECK)", "Refuse par la base" in txt(r))
r = c.post("/articles/nouveau", data={**art, "ref": ref + "C"}, follow_redirects=True)
verif("CT-04 : designation en double refusee (UNIQUE)", "Refuse par la base" in txt(r))
r = c.post(f"/articles/{ref}", data={**art, "prix_unitaire_ht": "6000"}, follow_redirects=True)
verif("modification d'un article", "Article enregistre" in txt(r))
verif("filtre des articles par famille", ref in txt(c.get(f"/articles?famille={fam}")))
r = c.post(f"/familles/{fam}/supprimer", follow_redirects=True)
verif("famille utilisee : suppression refusee", "Suppression refusee" in txt(r))
r = c.post("/prestations/nouvelle", data=dict(references_=f"MO-{SUF}", designation=f"Pose test {SUF}", prix_journalier="8000"),
           follow_redirects=True)
verif("creation d'une prestation", "Prestation enregistree" in txt(r))
srv = sql("SELECT id_servise FROM servises WHERE references_=%s", (f"MO-{SUF}",))[0]["id_servise"]

# 4. devis de reference CT-01 (charge par le script 04)
ct = sql("SELECT d.iddoc FROM document d JOIN client c USING(code) WHERE c.nom LIKE 'Client Recette CT-01%%' "
         "AND d.type_doc='DEVIS' ORDER BY d.iddoc LIMIT 1")
if ct:
    page = txt(c.get(f"/devis/{ct[0]['iddoc']}"))
    t = totaux(page)
    verif("CT-01 : 765000 / 15300 / 749700 / 144317 / 894017",
          t == dict(ht="765000", remise="15300", net="749700", tva="144317", ttc="894017"), t)
    verif("CT-01 : sous-totaux 440 000 et 325 000", "440\u202f000" in page and "325\u202f000" in page)
else:
    print("INFO  devis CT-01 absent de la base : test ignore")

# 5. devis complet : creation, lignes, main-d'oeuvre, remise, emission
r = c.post("/devis/nouveau", data=dict(code=code), follow_redirects=True)
iddoc = id_dans_url(r, r"/devis/(\d+)")
sec = int(re.search(r"/sections/(\d+)/lignes", txt(r)).group(1))
verif("creation d'un devis brouillon", iddoc is not None)
c.post(f"/documents/{iddoc}/sections/{sec}/lignes", data=dict(ref=ref, quantite="3", prix_unitaire=""))
c.post(f"/documents/{iddoc}/sections/{sec}/lignes", data=dict(ref=ref, quantite="1.5", prix_unitaire="1000"))
r = c.post(f"/documents/{iddoc}/sections", data=dict(nom_section="II - Main-d'oeuvre"), follow_redirects=True)
sec2 = int(re.findall(r"/sections/(\d+)/mo", txt(r))[-1])
c.post(f"/documents/{iddoc}/sections/{sec2}/mo", data=dict(id_servise=srv, nombre_de_main_doeuvre="2", nombre_de_jour="3",
                                                       prix_journalier=""))
adr = sql("SELECT id_ad FROM adresse_client WHERE code=%s ORDER BY id_ad", (code,))[0]["id_ad"]
r = c.post(f"/documents/{iddoc}/entete", data=dict(remise_pct="10", remise_montant="0", id_ad_facturation=adr,
                                               date_validite="2027-01-31"), follow_redirects=True)
# 3 x 6000 + 1,5 x 1000 + 2 x 3 x 8000 = 18000 + 1500 + 48000 = 67500 ; remise 6750 ; net 60750 ; TVA 11694 ; TTC 72444
t = totaux(txt(r))
verif("calcul : 67500 / 6750 / 60750 / 11694 / 72444",
      t == dict(ht="67500", remise="6750", net="60750", tva="11694", ttc="72444"), t)
r = c.post(f"/documents/{iddoc}/entete", data=dict(remise_pct="10", remise_montant="500", id_ad_facturation=adr,
                                               date_validite="2027-01-31"), follow_redirects=True)
verif("CT-03 : remise en % ET en FCFA refusee", "Refuse par la base" in txt(r))
r = c.post(f"/documents/{iddoc}/entete", data=dict(remise_pct="0", remise_montant="0", exonere="1", motif_exoneration="",
                                               id_ad_facturation=adr, date_validite="2027-01-31"), follow_redirects=True)
verif("CT-03 : exoneration sans motif refusee", "Refuse par la base" in txt(r))

r = c.post(f"/documents/{iddoc}/emettre", follow_redirects=True)
m = re.search(r"DEV-\d{4}-\d{4}", txt(r))
verif("emission : numero DEV-AAAA-NNNN attribue", m, m.group(0) if m else "")
verif("devis emis : 2e emission refusee", "Emission refusee" in txt(c.post(f"/documents/{iddoc}/emettre", follow_redirects=True)))
r = c.post(f"/documents/{iddoc}/sections/{sec}/lignes", data=dict(ref=ref, quantite="1"), follow_redirects=True)
verif("devis emis : plus modifiable", "plus modifiable" in txt(r))
verif("devis emis : non supprimable", "plus modifiable" in txt(c.post(f"/documents/{iddoc}/supprimer", follow_redirects=True)))
r = c.post(f"/devis/{iddoc}/statut", data=dict(statut="accepte"), follow_redirects=True)
verif("devis emis : passage a 'accepte'", 'class="etat accepte"' in txt(r))

r = c.post("/devis/nouveau", data=dict(code=code), follow_redirects=True)
vide = id_dans_url(r, r"/devis/(\d+)")
verif("devis sans ligne : emission refusee", "Document sans ligne" in txt(c.post(f"/documents/{vide}/emettre", follow_redirects=True)))
verif("brouillon : suppression possible", "Brouillon supprime" in txt(c.post(f"/documents/{vide}/supprimer", follow_redirects=True)))

# 6. CT-06 : emissions simultanees depuis 2 sessions -> numeros consecutifs, sans doublon ni trou
N = 20
ids = []
for _ in range(2 * N):
    r = c.post("/devis/nouveau", data=dict(code=code), follow_redirects=True)
    i = id_dans_url(r, r"/devis/(\d+)")
    s = int(re.search(r"/sections/(\d+)/lignes", txt(r)).group(1))
    c.post(f"/documents/{i}/sections/{s}/lignes", data=dict(ref=ref, quantite="1"))
    ids.append(i)
refus = []


def emettre(lot):
    cl = session_de("commercial")   # le commercial emet les devis avec SON compte SQL
    for i in lot:
        if "Devis emis sous" not in txt(cl.post(f"/documents/{i}/emettre", follow_redirects=True)):
            refus.append(i)


fils = [threading.Thread(target=emettre, args=(ids[0::2],)), threading.Thread(target=emettre, args=(ids[1::2],))]
[f.start() for f in fils]
[f.join() for f in fils]
nums = sorted(int(x["num"][-4:]) for x in sql("SELECT num FROM document WHERE iddoc IN %s", (tuple(ids),)))
verif(f"CT-06 : {2 * N} emissions simultanees, aucun refus", not refus, f"refus : {len(refus)}")
verif("CT-06 : numeros consecutifs, sans doublon ni trou", nums == list(range(nums[0], nums[0] + 2 * N)),
      f"{nums[0]:04d} a {nums[-1]:04d}" if nums else "")

# 7. archivage
c.post(f"/clients/{code}/archiver")
verif("client archive : absent de la liste", nom not in txt(c.get("/clients")))
verif("client archive : absent des nouveaux devis", nom not in txt(c.get("/devis/nouveau")))
verif("client archive : visible dans les archives", nom in txt(c.get("/clients?archives=1")))
c.post(f"/clients/{code}/restaurer")

# 8. journal d'audit (si le script 05 est installe)
j = sql("SELECT COUNT(*) n FROM journal_audit WHERE action='EMISSION' AND nom_table='document' "
        "AND id_enregistrement IN %s", (tuple(ids),))[0]["n"]
verif("RG-20 : chaque emission est dans le journal d'audit", j == 2 * N, f"{j} / {2 * N}")


# 9. roles (RG-19) : l'interface ET la base refusent
r = commercial.get("/factures", follow_redirects=True)
verif("commercial : page des factures refusee", "Page reservee" in txt(r))
r = commercial.get("/entreprise", follow_redirects=True)
verif("commercial : parametres de l'entreprise refuses", "Page reservee" in txt(r))
r = comptable.get("/devis/nouveau", follow_redirects=True)
verif("comptable : creation de devis refusee", "Page reservee" in txt(r))
r = comptable.post("/articles/nouveau", data=dict(ref="X" + SUF, nom="x", designation="x" + SUF, prix_unitaire_ht="1",
                                                  unite="U", idfamille=fam), follow_redirects=True)
verif("comptable : creation d'article refusee", "Action reservee" in txt(r))


def refus_sql(user, password, requete):
    try:
        with connexion_sql(user, password) as cx, cx.cursor() as cur:
            cur.execute(requete)
        return False
    except pymysql.MySQLError:
        return True


verif("base : u_connexion ne lit pas les clients", refus_sql(*A.COMPTES["connexion"], "SELECT * FROM client"))
verif("base : u_commercial ne peut pas emettre une facture",
      refus_sql(*A.COMPTES["commercial"], "CALL emettre_facture(1)"))
verif("base : u_commercial ne peut pas saisir un reglement",
      refus_sql(*A.COMPTES["commercial"], "INSERT INTO reglement(date_reglement,montant,mode_reglement,iddoc,id_utilisateur)"
                                          " VALUES (CURRENT_DATE,1,'especes',1,1)"))

# 10. montant en lettres (EF-06, CT-02)
ct02 = {21: "vingt et un", 201: "deux cent un", 71: "soixante et onze", 80000: "quatre-vingt mille",
        80: "quatre-vingts", 180000: "cent quatre-vingt mille", 81: "quatre-vingt-un", 200000: "deux cent mille",
        91: "quatre-vingt-onze", 1988000: "un million neuf cent quatre-vingt-huit mille", 180: "cent quatre-vingts",
        2000000: "deux millions", 200: "deux cents",
        5594500: "cinq millions cinq cent quatre-vingt-quatorze mille cinq cents",
        70: "soixante-dix", 90: "quatre-vingt-dix"}
faux = [n for n, attendu in ct02.items() if sql("SELECT nombre_en_lettres(%s) l", (n,))[0]["l"] != attendu]
verif("CT-02 : les 14 cas du cahier des charges + 70 et 90", not faux, f"faux : {faux}" if faux else "16 / 16")
verif("montant en lettres : « deux millions de francs CFA »",
      sql("SELECT montant_en_lettres(2000000) l")[0]["l"] == "deux millions de francs CFA")
if ct:
    verif("CT-01 : TTC en lettres sur la fiche",
          "Huit cent quatre-vingt-quatorze mille dix-sept francs CFA" in txt(c.get(f"/devis/{ct[0]['iddoc']}")))

# 11. PDF (EF-08)
try:
    import pymupdf as fitz  # pymupdf, seulement pour lire le texte du PDF pendant le test
except ImportError:
    fitz = None
if ct:
    debut = time.perf_counter()
    r = commercial.get(f"/documents/{ct[0]['iddoc']}/pdf")
    duree = time.perf_counter() - debut
    pdf = r.data
    verif("PDF du devis CT-01 : fichier PDF genere", r.status_code == 200 and pdf[:4] == b"%PDF", r.mimetype)
    verif("ENF-07 : PDF genere en moins de 3 s", duree < 3, f"{duree:.2f} s")
    if fitz:
        doc = fitz.open(stream=pdf, filetype="pdf")
        texte = " ".join(" ".join(p.get_text() for p in doc).split())
        verif("PDF : A4 portrait", round(doc[0].rect.width) == 595 and round(doc[0].rect.height) == 842)
        verif("PDF : polices embarquees", all(f[1] != "n/a" for p in doc for f in p.get_fonts()) and doc[0].get_fonts())
        verif("PDF : mentions obligatoires (NIU, RCCM, TVA, TTC en lettres, mention ENSPY, Page x/y)",
              all(x in texte for x in ("NIU", "RCCM", "TVA 19,25", "quatre-vingt-quatorze mille dix-sept francs CFA",
                                       "projet pédagogique ENSPY", "Page 1/")))

# devis de 50 lignes : multi-pages, report, taille < 1 Mo (ENF-01, ENF-06)
r = c.post("/devis/nouveau", data=dict(code=code), follow_redirects=True)
gros = id_dans_url(r, r"/devis/(\d+)")
s_gros = int(re.search(r"/sections/(\d+)/lignes", txt(r)).group(1))
for k in range(50):
    c.post(f"/documents/{gros}/sections/{s_gros}/lignes", data=dict(ref=ref, quantite=str(k % 5 + 1)))
r = c.get(f"/documents/{gros}/pdf")
verif("PDF 50 lignes : moins de 1 Mo", r.data[:4] == b"%PDF" and len(r.data) < 1024 * 1024, f"{len(r.data) // 1024} Ko")
if fitz:
    doc = fitz.open(stream=r.data, filetype="pdf")
    texte = [p.get_text() for p in doc]
    verif("PDF 50 lignes : plusieurs pages, en-tete du tableau repete, report",
          len(doc) >= 2 and all("Désignation" in t for t in texte[:-1]) and "Report" in texte[1]
          and "Total à reporter" in texte[0], f"{len(doc)} pages")
    verif("PDF 50 lignes : cachet et signature sur la derniere page seulement",
          all(len(p.get_images()) == 1 for p in doc[:-1]) and len(doc[-1].get_images()) == 3)
c.post(f"/documents/{gros}/supprimer")

# 12. duplication (EF-13)
r = commercial.post(f"/devis/{iddoc}/dupliquer", follow_redirects=True)
dup = id_dans_url(r, r"/devis/(\d+)")
verif("duplication : nouveau devis brouillon, meme total", dup and dup != iddoc and 'class="etat brouillon"' in txt(r)
      and totaux(txt(r))["ttc"] == "72444")

# 13. devis accepte -> facture (EF-10), emission par le comptable
r = commercial.post(f"/devis/{iddoc}/facturer", follow_redirects=True)
verif("commercial : conversion en facture refusee", "Action reservee" in txt(r))
r = comptable.post(f"/devis/{dup}/facturer", follow_redirects=True)
verif("devis non accepte : conversion refusee", "Conversion refusee" in txt(r))
r = comptable.post(f"/devis/{iddoc}/facturer", follow_redirects=True)
fac = id_dans_url(r, r"/factures/(\d+)")
verif("conversion : facture brouillon creee sans ressaisie, meme total", fac and totaux(txt(r))["ttc"] == "72444")
r = comptable.post(f"/devis/{iddoc}/facturer", follow_redirects=True)
verif("devis deja facture : 2e conversion refusee", "deja une facture" in txt(r))
r = commercial.post(f"/documents/{fac}/emettre", follow_redirects=True)
verif("commercial : emission de la facture refusee", "Emission refusee" in txt(r))
r = comptable.post(f"/documents/{fac}/emettre", follow_redirects=True)
m = re.search(r"FAC-\d{4}-\d{4}", txt(r))
verif("emission de la facture : numero FAC-AAAA-NNNN", m, m.group(0) if m else "")

# 14. reglements (EF-12)
def reste(page):
    m = re.search(r'id="reste">([^<]+) FCFA', page)
    return m.group(1).replace("\u202f", "") if m else None


r = comptable.post(f"/factures/{fac}/reglements", data=dict(montant="20000", mode_reglement="mobile_money",
                                                           reference_reglement="MM-TEST"), follow_redirects=True)
verif("reglement partiel accepte, reste a payer 52444", "Reglement enregistre" in txt(r) and reste(txt(r)) == "52444")
verif("statut : partiellement payee", 'class="etat partiellement_payee"' in txt(r))
r = comptable.post(f"/factures/{fac}/reglements", data=dict(montant="52445", mode_reglement="especes"), follow_redirects=True)
verif("reglement superieur au reste a payer : refuse par la base", "Reglement refuse" in txt(r))
r = comptable.post(f"/factures/{fac}/reglements", data=dict(montant="52444", mode_reglement="virement"), follow_redirects=True)
verif("solde regle : facture payee, reste 0", 'class="etat payee"' in txt(r) and reste(txt(r)) == "0")

# 15. facture d'avoir (EF-11)
r = comptable.post(f"/factures/{fac}/avoir", data=dict(motif=""), follow_redirects=True)
verif("avoir sans motif : refuse", "Avoir refuse" in txt(r))
r = comptable.post(f"/factures/{fac}/avoir", data=dict(motif="Geste commercial (test)"), follow_redirects=True)
av = id_dans_url(r, r"/factures/(\d+)")
verif("avoir : brouillon qui reference la facture d'origine", av and "facture d'origine" in txt(r) and m.group(0) in txt(r))
r = comptable.post(f"/documents/{av}/emettre", follow_redirects=True)
ma = re.search(r"AV-\d{4}-\d{4}", txt(r))
verif("emission de l'avoir : numero AV-AAAA-NNNN", ma, ma.group(0) if ma else "")
r = comptable.post(f"/factures/{fac}/avoir", data=dict(motif="Avoir de trop (test)"), follow_redirects=True)
av2 = id_dans_url(r, r"/factures/(\d+)")
r = comptable.post(f"/documents/{av2}/emettre", follow_redirects=True)
verif("total des avoirs superieur a la facture : emission refusee", "Emission refusee" in txt(r))
comptable.post(f"/documents/{av2}/supprimer")
verif("liste des factures : facture et avoir visibles",
      m.group(0) in txt(comptable.get("/factures")) and ma and ma.group(0) in txt(comptable.get("/factures?type=AVOIR")))
if fitz:
    texte = "".join(p.get_text() for p in fitz.open(stream=comptable.get(f"/documents/{av}/pdf").data, filetype="pdf"))
    verif("PDF de l'avoir : titre et facture d'origine", "FACTURE D'AVOIR" in texte and m.group(0) in texte)

# 16. expiration automatique (EF-09)
env = sql("SELECT d.iddoc FROM document d WHERE d.type_doc='DEVIS' AND d.statut='envoye' ORDER BY d.iddoc DESC LIMIT 1")
if env:
    sql("UPDATE devis SET date_validite = CURRENT_DATE - INTERVAL 1 DAY WHERE iddoc=%s", (env[0]["iddoc"],))
    commercial.get("/devis")
    verif("devis envoye dont la validite est passee : expire automatiquement",
          sql("SELECT statut FROM document WHERE iddoc=%s", (env[0]["iddoc"],))[0]["statut"] == "expire")

# 17. parametres de l'entreprise et journal
e = sql("SELECT * FROM entreprise WHERE code=1")[0]
form = {k: ("" if v is None else str(v)) for k, v in e.items() if k != "code"}
r = c.post("/entreprise", data={**form, "slogan": f"Slogan test {SUF}"}, follow_redirects=True)
verif("admin : parametres de l'entreprise modifies", "entreprise enregistres" in txt(r)
      and sql("SELECT slogan FROM entreprise WHERE code=1")[0]["slogan"] == f"Slogan test {SUF}")
c.post("/entreprise", data=form)
verif("journal d'audit visible par l'admin", "EMISSION" in txt(c.get("/journal")))
r = c.post("/deconnexion", follow_redirects=True)
verif("deconnexion", "Vous etes deconnecte" in txt(r) and "/connexion" in c.get("/devis").headers.get("Location", ""))

print(f"\n{sum(resultats)} / {len(resultats)} tests reussis.")
print("RESULTAT : TOUT PASSE" if all(resultats) else "RESULTAT : IL Y A DES ECHECS (lignes ECHEC ci-dessus)")
sys.exit(0 if all(resultats) else 1)
