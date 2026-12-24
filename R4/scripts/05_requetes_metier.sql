
-- Regle commune : "vendu" = ligne d'une FACTURE emise (statut different de brouillon),
-- hors factures annulees par un avoir. Les devis et les avoirs ne comptent pas comme ventes.

USE projet_devis_test;

-- Q1. Quel produit se vend le plus ? (top 10 par quantite vendue)
SELECT a.ref, a.designation, SUM(l.quantite) AS quantite_vendue,
       SUM(ROUND(l.quantite * l.prix_unitaire)) AS chiffre_affaires_ht
FROM ligne_document l
JOIN section s  ON s.id_section = l.id_section
JOIN document d ON d.iddoc = s.iddoc
JOIN article a  ON a.ref = l.ref
WHERE d.type_doc = 'FACTURE' AND d.statut NOT IN ('brouillon','annulee_par_avoir')
GROUP BY a.ref, a.designation
ORDER BY quantite_vendue DESC, chiffre_affaires_ht DESC
LIMIT 10;

-- Q2. Quelles factures ne sont pas (entierement) payees ?
SELECT num, statut, ttc, regle AS deja_regle, reste_a_payer
FROM v_reste_a_payer
WHERE reste_a_payer > 0
ORDER BY reste_a_payer DESC;

-- Q3. Quel est le chiffre d'affaires HT par famille d'articles ?
SELECT f.nom_famille, COUNT(DISTINCT s.iddoc) AS nb_factures,
       SUM(l.quantite) AS quantite_vendue,
       SUM(ROUND(l.quantite * l.prix_unitaire)) AS chiffre_affaires_ht
FROM ligne_document l
JOIN section s  ON s.id_section = l.id_section
JOIN document d ON d.iddoc = s.iddoc
JOIN article a  ON a.ref = l.ref
JOIN famille f  ON f.idfamille = a.idfamille
WHERE d.type_doc = 'FACTURE' AND d.statut NOT IN ('brouillon','annulee_par_avoir')
GROUP BY f.nom_famille
ORDER BY chiffre_affaires_ht DESC;

-- Q4. Quels sont les 5 meilleurs clients (total TTC facture) ?
SELECT c.code, c.nom, c.type_client, COUNT(*) AS nb_factures, SUM(t.ttc) AS total_ttc
FROM v_totaux_document t
JOIN document d ON d.iddoc = t.iddoc
JOIN client c   ON c.code = d.code
WHERE t.type_doc = 'FACTURE' AND t.statut NOT IN ('brouillon','annulee_par_avoir')
GROUP BY c.code, c.nom, c.type_client
ORDER BY total_ttc DESC
LIMIT 5;

-- Q5. Quelles factures sont en retard (echeance depassee et reste a payer) ?
SELECT r.num, c.nom AS client, f.date_echeance, r.reste_a_payer
FROM v_reste_a_payer r
JOIN facture f  ON f.iddoc = r.iddoc
JOIN document d ON d.iddoc = r.iddoc
JOIN client c   ON c.code = d.code
WHERE r.reste_a_payer > 0 AND f.date_echeance < CURRENT_DATE
ORDER BY f.date_echeance;

-- Q6. Quel est le chiffre d'affaires par mois (HT net apres remise et TTC) ?
SELECT EXTRACT(YEAR FROM d.datecreation) AS annee, EXTRACT(MONTH FROM d.datecreation) AS mois,
       COUNT(*) AS nb_factures, SUM(t.net_ht) AS ca_ht, SUM(t.ttc) AS ca_ttc
FROM v_totaux_document t
JOIN document d ON d.iddoc = t.iddoc
WHERE t.type_doc = 'FACTURE' AND t.statut NOT IN ('brouillon','annulee_par_avoir')
GROUP BY EXTRACT(YEAR FROM d.datecreation), EXTRACT(MONTH FROM d.datecreation)
ORDER BY annee, mois;

-- Q7. Combien de devis par statut, et quel est le taux d'acceptation ?
SELECT statut, COUNT(*) AS nb_devis,
       ROUND(100 * COUNT(*) / (SELECT COUNT(*) FROM document WHERE type_doc = 'DEVIS'), 1) AS pourcentage
FROM document
WHERE type_doc = 'DEVIS'
GROUP BY statut
ORDER BY nb_devis DESC;

-- Q8. Quels devis attendent encore une reponse du client ?
SELECT d.num, c.nom AS client, dv.date_validite, t.ttc AS montant_ttc
FROM document d
JOIN devis dv ON dv.iddoc = d.iddoc
JOIN client c ON c.code = d.code
JOIN v_totaux_document t ON t.iddoc = d.iddoc
WHERE d.statut = 'envoye'
ORDER BY dv.date_validite;

-- Q9. Quels modes de reglement sont les plus utilises ?
SELECT mode_reglement, COUNT(*) AS nb_reglements, SUM(montant) AS total_encaisse
FROM reglement
GROUP BY mode_reglement
ORDER BY total_encaisse DESC;

-- Q10. Quels articles n'ont jamais ete factures (stock dormant) ?
SELECT a.ref, a.designation, f.nom_famille, a.prix_unitaire_ht
FROM article a
JOIN famille f ON f.idfamille = a.idfamille
WHERE NOT EXISTS (
  SELECT 1 FROM ligne_document l
  JOIN section s  ON s.id_section = l.id_section
  JOIN document d ON d.iddoc = s.iddoc
  WHERE l.ref = a.ref AND d.type_doc = 'FACTURE' AND d.statut <> 'brouillon')
ORDER BY f.nom_famille, a.ref;