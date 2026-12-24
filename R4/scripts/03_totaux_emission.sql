
USE projet_devis_test;

DROP PROCEDURE IF EXISTS emettre_document;
DROP PROCEDURE IF EXISTS emettre_devis;
DROP PROCEDURE IF EXISTS emettre_facture;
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
-- Emission d'un document (EBD-05) : tout se passe dans UNE transaction ; le verrou
-- pris sur le compteur (FOR UPDATE) est garde jusqu'au COMMIT, donc deux sessions
-- ne peuvent pas obtenir le meme numero. A appeler hors transaction (START TRANSACTION
-- valide une transaction deja ouverte).
CREATE PROCEDURE emettre_document(IN p INT)
BEGIN
  DECLARE v_type VARCHAR(10); DECLARE v_statut VARCHAR(25); DECLARE v_date DATE; DECLARE v_num VARCHAR(20);
  DECLARE v_origine INT; DECLARE v_statut_origine VARCHAR(25);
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
  -- Avoir : verrou sur la facture d'origine, total des avoirs <= TTC de la facture
  IF v_type='AVOIR' THEN
    SELECT id_facture_origine INTO v_origine FROM facture WHERE iddoc=p;
    SELECT statut INTO v_statut_origine FROM document WHERE iddoc=v_origine FOR UPDATE;
    IF v_statut_origine IS NULL OR v_statut_origine IN ('brouillon','annulee_par_avoir') THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Avoir : facture d''origine invalide';
    END IF;
    IF (SELECT ttc FROM v_totaux_document WHERE iddoc=p) >
       (SELECT ttc - avoirs FROM v_reste_a_payer WHERE iddoc=v_origine) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Avoir superieur a la facture';
    END IF;
  END IF;
  IF (SELECT total_ht FROM v_totaux_document WHERE iddoc=p)=0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Document sans ligne';
  END IF;
  CALL prochain_numero(CASE v_type WHEN 'DEVIS' THEN 'DEV' WHEN 'FACTURE' THEN 'FAC' ELSE 'AV' END, YEAR(v_date), v_num);
  UPDATE document SET num=v_num, statut=IF(v_type='DEVIS','envoye','emise'), date_emission=v_date WHERE iddoc=p;
  IF v_type='AVOIR' AND (SELECT avoirs>=ttc FROM v_reste_a_payer WHERE iddoc=v_origine) THEN
    UPDATE document SET statut='annulee_par_avoir' WHERE iddoc=v_origine;
  END IF;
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

-- Enveloppes par type de document : un commercial n'a le droit que d'emettre un devis,
-- un comptable que d'emettre une facture ou un avoir (voir 07_roles_securite.sql).
DELIMITER $$
CREATE PROCEDURE emettre_devis(IN p INT)
BEGIN
  IF NOT EXISTS (SELECT 1 FROM document WHERE iddoc=p AND type_doc='DEVIS') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Ce document n''est pas un devis';
  END IF;
  CALL emettre_document(p);
END$$
CREATE PROCEDURE emettre_facture(IN p INT)
BEGIN
  IF NOT EXISTS (SELECT 1 FROM document WHERE iddoc=p AND type_doc IN ('FACTURE','AVOIR')) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Ce document n''est ni une facture ni un avoir';
  END IF;
  CALL emettre_document(p);
END$$
DELIMITER ;