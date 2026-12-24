
-- A lancer apres 01 a 04. Executer bloc par bloc (un refus arrete un script entier).
USE projet_devis_test;
SET @id_utilisateur = 3;   -- comptable.test

-- ===== T1. Reglement : jamais plus que le reste a payer (RG-18) =====
SELECT iddoc, reste_a_payer INTO @f, @reste FROM v_reste_a_payer WHERE reste_a_payer > 1 LIMIT 1;
START TRANSACTION;
-- T1a ACCEPTE : le reste exact
INSERT INTO reglement (montant, mode_reglement, iddoc, id_utilisateur) VALUES (@reste, 'virement', @f, 3);
ROLLBACK;
START TRANSACTION;
-- T1b REFUSE : reste + 1  -> "Paiement superieur au reste a payer"
INSERT INTO reglement (montant, mode_reglement, iddoc, id_utilisateur) VALUES (@reste + 1, 'virement', @f, 3);
ROLLBACK;

-- ===== T2. Numero immuable et document numerote non supprimable =====
SELECT iddoc INTO @d FROM document WHERE type_doc='DEVIS' AND num IS NOT NULL LIMIT 1;
-- T2a REFUSE : changer le numero -> "Modification du numero interdite"
UPDATE document SET num = 'DEV-2026-9999' WHERE iddoc = @d;
-- T2b REFUSE : supprimer un devis numerote -> "suppression interdite"
DELETE FROM document WHERE iddoc = @d;

-- ===== T3. Facture emise immuable (CT-05) =====
SELECT l.id_ligne_document INTO @l
FROM ligne_document l JOIN section s USING (id_section) JOIN document d USING (iddoc)
WHERE d.type_doc='FACTURE' AND d.statut <> 'brouillon' LIMIT 1;
-- REFUSE -> "Facture emise : contenu non modifiable"
UPDATE ligne_document SET quantite = quantite + 1 WHERE id_ligne_document = @l;

-- ===== T4. CHECK : prix 0 / quantite negative (CT-03) et doublon (CT-04) =====
-- REFUSE (CHECK)
INSERT INTO article (ref,nom,designation,prix_unitaire_ht,unite,idfamille) VALUES ('T-0','x','Article test zero',0,'U',1);
-- REFUSE (UNIQUE) : meme designation qu'un article existant
INSERT INTO article (ref,nom,designation,prix_unitaire_ht,unite,idfamille)
SELECT 'T-DUP','x',designation,1000,'U',idfamille FROM article LIMIT 1;

-- ===== T5. Numerotation sans trou : apres emission, les numeros se suivent =====
SELECT type_doc, COUNT(*) AS nb, MIN(num) AS premier, MAX(num) AS dernier
FROM document WHERE num IS NOT NULL GROUP BY type_doc;   -- nb doit egaler le dernier numero

-- ===== T6. Audit : les actions sont journalisees =====
SELECT action, nom_table, COUNT(*) FROM journal_audit GROUP BY action, nom_table;
