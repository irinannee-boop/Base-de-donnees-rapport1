"""Test automatique de l'application EVTMM (R4), sans navigateur.

    python tests\\test_parcours.py

Il utilise la meme base que l'application (variables DB_HOST, DB_PORT, DB_USER, DB_PASSWORD, DB_NAME).
ATTENTION : il AJOUTE des donnees de test (clients, articles, devis emis). A lancer sur une base de test ;
ensuite, rechargez la base avec  .\\lancer.ps1 -ChargerBase  pour repartir propre.
"""
import os
import re
import sys
import threading
import uuid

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


def sql(requete, args=None):
    with A.app.test_request_context():
        return A.rows(requete, args)


def id_dans_url(r, motif):
    m = re.search(motif, r.request.path)
    return int(m.group(1)) if m else None


def totaux(page):
    return {k: re.search(rf'id="t-{k}">([^<]+)<', page).group(1).replace("\u202f", "")
            for k in ("ht", "remise", "net", "tva", "ttc")}


c = A.app.test_client()
print(f"Base testee : {A.CONFIG['database']} sur {A.CONFIG['host']}:{A.CONFIG['port']}  (suffixe {SUF})\n")

# 0. l'application et la base repondent
r = c.get("/sante")
verif("l'application et la base repondent (/sante)", r.status_code == 200, r.get_json())
if r.status_code != 200:
    sys.exit("Base injoignable : verifiez MySQL et DB_PASSWORD.")

# 1. toutes les pages s'ouvrent
for url in ("/devis", "/devis/nouveau", "/clients", "/clients?archives=1", "/clients/nouveau",
            "/articles", "/articles/nouveau", "/familles", "/prestations", "/prestations/nouvelle"):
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
c.post(f"/devis/{iddoc}/sections/{sec}/lignes", data=dict(ref=ref, quantite="3", prix_unitaire=""))
c.post(f"/devis/{iddoc}/sections/{sec}/lignes", data=dict(ref=ref, quantite="1.5", prix_unitaire="1000"))
r = c.post(f"/devis/{iddoc}/sections", data=dict(nom_section="II - Main-d'oeuvre"), follow_redirects=True)
sec2 = int(re.findall(r"/sections/(\d+)/mo", txt(r))[-1])
c.post(f"/devis/{iddoc}/sections/{sec2}/mo", data=dict(id_servise=srv, nombre_de_main_doeuvre="2", nombre_de_jour="3",
                                                       prix_journalier=""))
adr = sql("SELECT id_ad FROM adresse_client WHERE code=%s ORDER BY id_ad", (code,))[0]["id_ad"]
r = c.post(f"/devis/{iddoc}/entete", data=dict(remise_pct="10", remise_montant="0", id_ad_facturation=adr,
                                               date_validite="2027-01-31"), follow_redirects=True)
# 3 x 6000 + 1,5 x 1000 + 2 x 3 x 8000 = 18000 + 1500 + 48000 = 67500 ; remise 6750 ; net 60750 ; TVA 11694 ; TTC 72444
t = totaux(txt(r))
verif("calcul : 67500 / 6750 / 60750 / 11694 / 72444",
      t == dict(ht="67500", remise="6750", net="60750", tva="11694", ttc="72444"), t)
r = c.post(f"/devis/{iddoc}/entete", data=dict(remise_pct="10", remise_montant="500", id_ad_facturation=adr,
                                               date_validite="2027-01-31"), follow_redirects=True)
verif("CT-03 : remise en % ET en FCFA refusee", "Refuse par la base" in txt(r))
r = c.post(f"/devis/{iddoc}/entete", data=dict(remise_pct="0", remise_montant="0", exonere="1", motif_exoneration="",
                                               id_ad_facturation=adr, date_validite="2027-01-31"), follow_redirects=True)
verif("CT-03 : exoneration sans motif refusee", "Refuse par la base" in txt(r))

r = c.post(f"/devis/{iddoc}/emettre", follow_redirects=True)
m = re.search(r"DEV-\d{4}-\d{4}", txt(r))
verif("emission : numero DEV-AAAA-NNNN attribue", m, m.group(0) if m else "")
verif("devis emis : 2e emission refusee", "Emission refusee" in txt(c.post(f"/devis/{iddoc}/emettre", follow_redirects=True)))
r = c.post(f"/devis/{iddoc}/sections/{sec}/lignes", data=dict(ref=ref, quantite="1"), follow_redirects=True)
verif("devis emis : plus modifiable", "plus modifiable" in txt(r))
verif("devis emis : non supprimable", "plus modifiable" in txt(c.post(f"/devis/{iddoc}/supprimer", follow_redirects=True)))
r = c.post(f"/devis/{iddoc}/statut", data=dict(statut="accepte"), follow_redirects=True)
verif("devis emis : passage a 'accepte'", 'class="etat accepte"' in txt(r))

r = c.post("/devis/nouveau", data=dict(code=code), follow_redirects=True)
vide = id_dans_url(r, r"/devis/(\d+)")
verif("devis sans ligne : emission refusee", "Document sans ligne" in txt(c.post(f"/devis/{vide}/emettre", follow_redirects=True)))
verif("brouillon : suppression possible", "Brouillon supprime" in txt(c.post(f"/devis/{vide}/supprimer", follow_redirects=True)))

# 6. CT-06 : emissions simultanees depuis 2 sessions -> numeros consecutifs, sans doublon ni trou
N = 20
ids = []
for _ in range(2 * N):
    r = c.post("/devis/nouveau", data=dict(code=code), follow_redirects=True)
    i = id_dans_url(r, r"/devis/(\d+)")
    s = int(re.search(r"/sections/(\d+)/lignes", txt(r)).group(1))
    c.post(f"/devis/{i}/sections/{s}/lignes", data=dict(ref=ref, quantite="1"))
    ids.append(i)
refus = []


def emettre(lot):
    cl = A.app.test_client()
    for i in lot:
        if "Devis emis sous" not in txt(cl.post(f"/devis/{i}/emettre", follow_redirects=True)):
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

print(f"\n{sum(resultats)} / {len(resultats)} tests reussis.")
print("RESULTAT : TOUT PASSE" if all(resultats) else "RESULTAT : IL Y A DES ECHECS (lignes ECHEC ci-dessus)")
sys.exit(0 if all(resultats) else 1)
