-- 03 (MySQL 8) : apres 01 et 02
USE projet_devis_test;

DROP PROCEDURE IF EXISTS emettre_document;
DROP VIEW IF EXISTS v_sous_totaux_section;
DROP VIEW IF EXISTS v_reste_a_payer;
DROP VIEW IF EXISTS v_totaux_document;
CREATE VIEW v_totaux_document AS
WITH brut AS (
  SELECT d.iddoc,
    COALESCE((SELECT SUM(ROUND(l.quantite * l.prix_unitaire))
              FROM section s JOIN ligne_document l USING (id_section)
              WHERE s.iddoc = d.iddoc), 0)
  + COALESCE((SELECT SUM(ROUND(m.nombre_de_main_doeuvre * m.nombre_de_jour * m.prix_journalier))
              FROM section s JOIN ligne_main_doeuvre m USING (id_section)
              WHERE s.iddoc = d.iddoc), 0) AS total_ht
  FROM document d
), rem AS (
  SELECT d.iddoc, d.num, d.type_doc, d.statut, b.total_ht,
    LEAST(b.total_ht, ROUND(b.total_ht * d.remise_pct / 100) + d.remise_montant) AS remise,
    CASE WHEN d.exonere THEN 0 ELSE t.taux END AS taux
  FROM document d JOIN brut b USING (iddoc) JOIN tva t USING (idvtva)
)
SELECT iddoc, num, type_doc, statut, total_ht, remise,
  total_ht - remise AS net_ht,
  ROUND((total_ht - remise) * taux / 100) AS tva,
  total_ht - remise + ROUND((total_ht - remise) * taux / 100) AS ttc
FROM rem;

CREATE VIEW v_reste_a_payer AS
SELECT x.iddoc, x.num, x.statut, x.ttc, x.regle, x.avoirs,
  GREATEST(x.ttc - x.regle - x.avoirs, 0) AS reste_a_payer
FROM (
  SELECT t.iddoc, t.num, t.statut, t.ttc,
    COALESCE((SELECT SUM(montant) FROM reglement r WHERE r.iddoc=t.iddoc),0) AS regle,
    COALESCE((SELECT SUM(ta.ttc) FROM facture fa JOIN v_totaux_document ta ON ta.iddoc=fa.iddoc
              WHERE fa.id_facture_origine=t.iddoc AND ta.type_doc='AVOIR' AND ta.statut<>'brouillon'),0) AS avoirs
  FROM v_totaux_document t
  WHERE t.type_doc='FACTURE' AND t.statut<>'brouillon'
) x;

DELIMITER $$
-- CORRECTION EBD-05 : tout se fait dans UNE transaction. Le verrou pris sur le compteur
-- (SELECT ... FOR UPDATE dans prochain_numero) reste tenu jusqu'au COMMIT : deux emissions
-- simultanees se mettent en file et aucun numero n'est saute ni attribue deux fois.
-- A appeler en mode autocommit (ne pas ouvrir de transaction avant l'appel).
CREATE PROCEDURE emettre_document(IN p INT)
BEGIN
  DECLARE v_type VARCHAR(10); DECLARE v_statut VARCHAR(25); DECLARE v_date DATE; DECLARE v_num VARCHAR(20);
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;
  START TRANSACTION;
  SELECT type_doc, statut, datecreation INTO v_type, v_statut, v_date FROM document WHERE iddoc=p FOR UPDATE;
  IF v_statut IS NULL OR v_statut<>'brouillon' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Document inexistant ou deja emis';
  END IF;
  IF (SELECT total_ht FROM v_totaux_document WHERE iddoc=p)=0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Document sans ligne';
  END IF;
  CALL prochain_numero(CASE v_type WHEN 'DEVIS' THEN 'DEV' WHEN 'FACTURE' THEN 'FAC' ELSE 'AV' END, YEAR(v_date), v_num);
  UPDATE document SET num=v_num, statut=IF(v_type='DEVIS','envoye','emise') WHERE iddoc=p;
  COMMIT;
END$$
DELIMITER ;
-- Tâche 4 (RG-8 / EF-05) : sous-total HT de chaque partie (section) d'un devis ou d'une facture

CREATE OR REPLACE VIEW v_sous_totaux_section AS
SELECT
  s.iddoc,
  s.id_section,
  s.num_section,
  s.nom_section,
  COALESCE((
    SELECT SUM(ROUND(l.quantite * l.prix_unitaire))
    FROM ligne_document l
    WHERE l.id_section = s.id_section
  ), 0)
  +
  COALESCE((
    SELECT SUM(ROUND(m.nombre_de_main_doeuvre * m.nombre_de_jour * m.prix_journalier))
    FROM ligne_main_doeuvre m
    WHERE m.id_section = s.id_section
  ), 0) AS sous_total_ht
FROM section s;
