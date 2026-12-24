"""PDF d'un devis, d'une facture ou d'un avoir (EF-08, exigences ENF-01 a ENF-06 du cahier des charges).

- A4 portrait, marges de 18 mm, polices embarquees (Bitstream Vera, fournie avec reportlab), noir et blanc ;
- en-tete sur chaque page : logo et identite de l'entreprise (lue en base, table entreprise) ;
- bloc document et bloc client ; tableau No / designation / unite / quantite / P.U. HT / montant HT,
  parties avec sous-totaux, main-d'oeuvre distincte ;
- pied : totaux, montant TTC en lettres, conditions, banque, cachet et signature (derniere page seulement),
  mention pedagogique obligatoire sur chaque page ;
- multi-pages : en-tete du tableau repete, « Page x/y », report des totaux.
Tous les montants viennent de la base (vues v_totaux_document, v_sous_totaux_section) : rien n'est recalcule ici
sauf le cumul « a reporter » d'une page a l'autre.
"""
import io
import os
from decimal import Decimal

import reportlab
from reportlab.lib.pagesizes import A4
from reportlab.lib.units import mm
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.pdfgen import canvas

_POLICES = os.path.join(os.path.dirname(reportlab.__file__), "fonts")
for _nom, _fichier in (("Vera", "Vera.ttf"), ("Vera-Gras", "VeraBd.ttf"), ("Vera-Ital", "VeraIt.ttf")):
    if _nom not in pdfmetrics.getRegisteredFontNames():
        pdfmetrics.registerFont(TTFont(_nom, os.path.join(_POLICES, _fichier)))

MENTION = "Document généré dans le cadre d'un projet pédagogique ENSPY – sans valeur commerciale ni fiscale"
L, H = A4
MARGE = 18 * mm
LARG = L - 2 * MARGE
# colonnes : No, designation, unite, quantite, P.U. HT, montant HT
COLS = [24, 221, 38, 52, 72, LARG - 24 - 221 - 38 - 52 - 72]
X = [MARGE]
for _w in COLS:
    X.append(X[-1] + _w)
HAUT_ENTETE = 74            # en-tete de page (logo + identite)
HAUT_PIED = 26              # mention pedagogique + numero de page
BAS = MARGE + HAUT_PIED     # rien ne s'ecrit sous cette ligne (hors pied de page)
HAUT_TOTAUX = 250           # totaux + lettres + conditions + banque + cachet/signature
TAILLE = 8.5


def montant(n):
    return f"{int(Decimal(n)):,}".replace(",", "\u00a0")


def quantite(n):
    n = Decimal(n)
    return str(int(n)) if n == n.to_integral() else f"{n.normalize():f}".replace(".", ",")


def date_fr(d):
    return d.strftime("%d/%m/%Y") if d else "—"


def couper(texte, police, taille, largeur):
    """Decoupe un texte en lignes qui tiennent dans `largeur`."""
    lignes, courante = [], ""
    for mot in str(texte or "").split():
        essai = (courante + " " + mot).strip()
        if pdfmetrics.stringWidth(essai, police, taille) <= largeur:
            courante = essai
        else:
            if courante:
                lignes.append(courante)
            courante = mot
    if courante:
        lignes.append(courante)
    return lignes or [""]


# --------------------------------------------------------------------------- lignes du tableau
def construire_lignes(sections):
    """Liste des rangees du tableau : (type, donnees, hauteur, montant compte dans le cumul)."""
    rangees, no = [], 0
    largeur_desig = COLS[1] - 6
    for s in sections:
        rangees.append(("partie", s["nom_section"], 17, 0))
        for l in s["lignes"]:
            no += 1
            txt = couper(l.get("designation") or l["nom"], "Vera", TAILLE, largeur_desig)[:3]
            rangees.append(("ligne", dict(no=no, desig=txt, unite=l["unite"], qte=quantite(l["quantite"]),
                                          pu=montant(l["prix_unitaire"]), total=montant(l["total"])),
                            5 + 10.5 * len(txt), Decimal(l["total"])))
        if s["mo"] and "main" not in s["nom_section"].lower():   # partie mixte : sous-titre distinct
            rangees.append(("sous-titre", "Main-d'œuvre", 14, 0))
        if s["mo"]:
            for m in s["mo"]:
                no += 1
                d = f"{m['designation']} — {m['nombre_de_main_doeuvre']} pers. × {quantite(m['nombre_de_jour'])} j"
                txt = couper(d, "Vera", TAILLE, largeur_desig)[:3]
                pj = Decimal(m["nombre_de_main_doeuvre"]) * Decimal(m["nombre_de_jour"])
                rangees.append(("ligne", dict(no=no, desig=txt, unite="j", qte=quantite(pj),
                                              pu=montant(m["prix_journalier"]), total=montant(m["total"])),
                                5 + 10.5 * len(txt), Decimal(m["total"])))
        rangees.append(("sous-total", (s["nom_section"], montant(s["sous_total_ht"])), 16, 0))
    return rangees


def paginer(rangees, haut_page1, haut_suivantes):
    """Repartit les rangees sur les pages ; renvoie (pages, totaux_sur_nouvelle_page)."""
    pages, courante, place = [], [], haut_page1
    for r in rangees:
        if r[2] > place - 15:        # 15 = rangee « Total a reporter »
            pages.append(courante)
            courante, place = [], haut_suivantes - 15   # 15 = rangee « Report »
        courante.append(r)
        place -= r[2]
    pages.append(courante)
    # le bloc des totaux (avec cachet et signature) va sur la derniere page s'il y a la place, sinon sur une page a lui
    return pages, place < HAUT_TOTAUX


# --------------------------------------------------------------------------- dessin
def generer(d, t, taux, sections, lettres, ent, adr, lieu, dossier_images):
    tampon = io.BytesIO()
    c = canvas.Canvas(tampon, pagesize=A4, pageCompression=1, initialFontName="Vera", initialFontSize=9)
    titre = {"DEVIS": "DEVIS", "FACTURE": "FACTURE", "AVOIR": "FACTURE D'AVOIR"}[d["type_doc"]]
    c.setTitle(f"{titre} {d['num'] or '(brouillon)'} - {ent['sigle']}")
    c.setAuthor(ent["raison_social"])

    haut_corps = H - MARGE - HAUT_ENTETE - 18           # sous l'en-tete de page
    haut_page1 = haut_corps - 150 - 20 - BAS            # bloc document/client + en-tete du tableau
    haut_suiv = haut_corps - 20 - BAS
    rangees = construire_lignes(sections)
    pages, page_de_plus = paginer(rangees, haut_page1, haut_suiv)
    total_pages = len(pages) + (1 if page_de_plus else 0)

    def image(nom, x, y, h, ancre="gauche"):
        chemin = os.path.join(dossier_images, nom or "")
        if not nom or not os.path.isfile(chemin):
            return 0
        from reportlab.lib.utils import ImageReader
        img = ImageReader(chemin)
        iw, ih = img.getSize()
        w = h * iw / ih
        c.drawImage(img, x - w if ancre == "droite" else x, y, w, h, mask="auto")
        return w

    def entete_page(no):
        haut = H - MARGE
        image(ent["logo"], MARGE, haut - 56, 56)
        lignes = [
            ("Vera-Gras", 10.5, ent["raison_social"]),
            ("Vera", 8, f"{ent['forme_juridique']} au capital de {montant(ent['capital'])} FCFA"
                         + (f" – {ent['activite']}" if ent.get("activite") else "")),
            ("Vera", 8, f"{ent['quartier']}, {ent['ville']} – {ent['boite_postale']}"),
            ("Vera", 8, "Tél. : " + " / ".join(x for x in (ent["telephone"], ent.get("telephone_2")) if x)),
            ("Vera", 8, "E-mail : " + ent["email"] + (f" – {ent['site_web']}" if ent.get("site_web") else "")),
            ("Vera", 8, f"NIU : {ent['niu']} – RCCM : {ent['rccm']}"),
        ]
        y = haut - 9
        for police, taille, txt in lignes:
            c.setFont(police, taille)
            c.drawRightString(L - MARGE, y, txt)
            y -= taille + 2.6
        c.setLineWidth(0.8)
        c.line(MARGE, haut - HAUT_ENTETE + 4, L - MARGE, haut - HAUT_ENTETE + 4)
        # pied de page : mention pedagogique obligatoire + numero de page
        c.setLineWidth(0.4)
        c.line(MARGE, MARGE + 17, L - MARGE, MARGE + 17)
        c.setFont("Vera-Ital", 7)
        c.drawString(MARGE, MARGE + 7, MENTION)
        c.setFont("Vera", 7.5)
        c.drawRightString(L - MARGE, MARGE + 7, f"Page {no}/{total_pages}")
        if d["statut"] == "brouillon":
            c.saveState()
            c.setFillGray(0.88)
            c.setFont("Vera-Gras", 70)
            c.translate(L / 2, H / 2)
            c.rotate(40)
            c.drawCentredString(0, 0, "BROUILLON")
            c.restoreState()

    def blocs_document(y):
        # type, numero, dates
        c.setFont("Vera-Gras", 17)
        c.drawString(MARGE, y - 16, titre)
        c.setFont("Vera-Gras", 10)
        c.drawString(MARGE, y - 32, f"N° {d['num']}" if d["num"] else "Brouillon – non émis (sans numéro)")
        infos = [("Date d'émission", date_fr(d.get("date_emission"))), ("Date de création", date_fr(d["datecreation"]))]
        if d["type_doc"] == "DEVIS":
            infos.append(("Valable jusqu'au", date_fr(d.get("date_validite"))))
        elif d["type_doc"] == "FACTURE":
            infos.append(("Échéance", date_fr(d.get("date_echeance"))))
            if d.get("num_devis"):
                infos.append(("Devis d'origine", d["num_devis"]))
        else:
            infos.append(("Facture d'origine", d.get("num_origine") or "—"))
        yy = y - 50
        for k, v in infos:
            c.setFont("Vera", 8.5)
            c.drawString(MARGE, yy, k + " :")
            c.setFont("Vera-Gras", 8.5)
            c.drawString(MARGE + 90, yy, str(v))
            yy -= 12
        if d["type_doc"] == "AVOIR" and d.get("motif_avoir"):
            c.setFont("Vera", 8.5)
            for i, txt in enumerate(couper("Motif : " + d["motif_avoir"], "Vera", 8.5, 230)[:2]):
                c.drawString(MARGE, yy - 12 * i, txt)
        # bloc client
        bx, bw = MARGE + LARG / 2 + 6, LARG / 2 - 6
        c.setLineWidth(0.6)
        c.rect(bx, y - 140, bw, 140)
        c.setFont("Vera", 7.5)
        c.drawString(bx + 8, y - 12, "CLIENT")
        c.setFont("Vera-Gras", 10)
        c.drawString(bx + 8, y - 26, couper(d["client"], "Vera-Gras", 10, bw - 16)[0])
        lignes = [f"Code client : {d['code']}"]
        if adr:
            lignes += couper(adr["adresse_complet"], "Vera", 8.5, bw - 16)[:2]
            lignes.append(", ".join(x for x in (adr.get("quartier"), adr["ville"], adr.get("boite_postale")) if x))
        lignes.append(f"Tél. : {d['num_tel']}")
        if d["type_client"] == "morale":
            lignes.append(f"NIU : {d['niu_client'] or '—'}")
        lieu_txt = "même adresse" if not lieu else f"{lieu['adresse_complet']}, {lieu['ville']}"
        lignes += couper("Lieu d'exécution : " + lieu_txt, "Vera", 8.5, bw - 16)[:2]
        c.setFont("Vera", 8.5)
        yy = y - 40
        for txt in lignes[:8]:
            c.drawString(bx + 8, yy, txt)
            yy -= 11.5
        return y - 150

    def entete_tableau(y):
        c.setFont("Vera-Gras", 8.5)
        noms = ["N°", "Désignation", "Unité", "Qté", "P.U. HT", "Montant HT"]
        for i, n in enumerate(noms):
            if i >= 3:
                c.drawRightString(X[i + 1] - 3, y - 12, n)
            else:
                c.drawString(X[i] + 3, y - 12, n)
        c.setLineWidth(0.8)
        c.line(MARGE, y, L - MARGE, y)
        c.line(MARGE, y - 17, L - MARGE, y - 17)
        return y - 17

    def ligne_cumul(y, libelle, valeur):
        c.setFont("Vera-Ital", 8.5)
        c.drawRightString(X[5] - 3, y - 11, libelle)
        c.setFont("Vera-Gras", 8.5)
        c.drawRightString(X[6] - 3, y - 11, montant(valeur))
        c.setLineWidth(0.3)
        c.line(X[4], y - 15, L - MARGE, y - 15)
        return y - 15

    def rangee(y, r):
        genre, v, h, _ = r
        if genre == "partie":
            c.setFont("Vera-Gras", 9)
            c.drawString(X[1] + 3, y - 12, v)
        elif genre == "sous-titre":
            c.setFont("Vera-Ital", 8.5)
            c.drawString(X[1] + 3, y - 10, v)
        elif genre == "ligne":
            c.setFont("Vera", TAILLE)
            base = y - 10
            c.drawString(X[0] + 3, base, str(v["no"]))
            for i, txt in enumerate(v["desig"]):
                c.drawString(X[1] + 3, base - 10.5 * i, txt)
            c.drawString(X[2] + 3, base, v["unite"])
            c.drawRightString(X[4] - 3, base, v["qte"])
            c.drawRightString(X[5] - 3, base, v["pu"])
            c.drawRightString(X[6] - 3, base, v["total"])
            c.setLineWidth(0.2)
            c.setStrokeGray(0.6)
            c.line(MARGE, y - h, L - MARGE, y - h)
            c.setStrokeGray(0)
        elif genre == "sous-total":
            c.setFont("Vera-Gras", 8.5)
            c.drawRightString(X[5] - 3, y - 11, f"Sous-total {v[0]}")
            c.drawRightString(X[6] - 3, y - 11, v[1])
            c.setLineWidth(0.6)
            c.line(X[3], y - 15, L - MARGE, y - 15)
        return y - h

    def bloc_totaux(y):
        # totaux a droite
        bx, bw = L - MARGE - 215, 215
        lignes = [("Total HT", montant(t["total_ht"]))]
        if t["remise"]:
            lignes.append((f"Remise ({quantite(d['remise_pct'])} %)" if d["remise_pct"] else "Remise", "− " + montant(t["remise"])))
        lignes.append(("Net HT", montant(t["net_ht"])))
        lignes.append(("TVA exonérée" if d["exonere"] else f"TVA {quantite(taux)} %", montant(t["tva"])))
        yy = y - 12
        c.setFont("Vera", 9)
        for k, v in lignes:
            c.drawString(bx + 6, yy, k)
            c.drawRightString(L - MARGE - 4, yy, v + " FCFA")
            yy -= 13
        c.setLineWidth(1)
        c.rect(bx, yy - 7, bw, 18)
        c.setFont("Vera-Gras", 10.5)
        c.drawString(bx + 6, yy - 1, "TOTAL TTC")
        c.drawRightString(L - MARGE - 4, yy - 1, montant(t["ttc"]) + " FCFA")
        # montant en lettres a gauche (EF-06)
        phrase = {"DEVIS": "Arrêté le présent devis à la somme de :",
                  "FACTURE": "Arrêtée la présente facture à la somme de :",
                  "AVOIR": "Arrêtée la présente facture d'avoir à la somme de :"}[d["type_doc"]]
        c.setFont("Vera", 8.5)
        c.drawString(MARGE, y - 12, phrase)
        c.setFont("Vera-Gras", 9)
        txt = lettres[:1].upper() + lettres[1:]
        for i, l in enumerate(couper(txt, "Vera-Gras", 9, LARG - bw - 20)[:4]):
            c.drawString(MARGE, y - 26 - 12 * i, l)
        if d["exonere"] and d.get("motif_exoneration"):
            c.setFont("Vera-Ital", 8)
            c.drawString(MARGE, y - 80, couper("Exonération de TVA : " + d["motif_exoneration"], "Vera-Ital", 8, LARG - bw - 20)[0])
        y -= 98
        # conditions et banque
        c.setFont("Vera-Gras", 8)
        c.drawString(MARGE, y, "Conditions")
        c.setFont("Vera", 7.5)
        yy = y - 10
        for l in couper(ent["condition_general"], "Vera", 7.5, LARG)[:4]:
            c.drawString(MARGE, yy, l)
            yy -= 9.5
        banque = f"Banque : {ent['banque']} – RIB : {ent['rib']}" + (f" – Mobile Money : {ent['mobile_money']}" if ent.get("mobile_money") else "")
        c.setFont("Vera-Gras", 7.5)
        for l in couper(banque, "Vera-Gras", 7.5, LARG)[:2]:
            c.drawString(MARGE, yy - 2, l)
            yy -= 9.5
        y = yy - 4
        # cachet et signature (derniere page uniquement, ENF-06)
        c.setFont("Vera", 8.5)
        c.drawRightString(L - MARGE, y - 8, f"Pour {ent['sigle']}, {ent['fonction_signataire']}")
        image(ent["cachet"], L - MARGE - 200, y - 100, 88)
        image(ent["signature"], L - MARGE, y - 70, 46, ancre="droite")
        c.setFont("Vera-Gras", 8.5)
        c.drawRightString(L - MARGE, y - 84, ent["nom_signataire"])

    # --- pages
    cumul = Decimal(0)
    for no, contenu in enumerate(pages, start=1):
        entete_page(no)
        y = H - MARGE - HAUT_ENTETE - 10
        if no == 1:
            y = blocs_document(y)
        y = entete_tableau(y)
        if no > 1:
            y = ligne_cumul(y, "Report", cumul)
        for r in contenu:
            y = rangee(y, r)
            cumul += r[3]
        dernier = no == len(pages)
        if not dernier:
            ligne_cumul(y, "Total à reporter", cumul)
            c.showPage()
        elif not page_de_plus:
            bloc_totaux(y - 14)
            c.showPage()
        else:
            c.showPage()
            entete_page(no + 1)
            bloc_totaux(H - MARGE - HAUT_ENTETE - 14)
            c.showPage()
    c.save()
    return tampon.getvalue()
