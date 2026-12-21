-- 02 (MySQL 8) : apres le 01
USE projet_devis_test;
USE projet_devis_test;

DROP PROCEDURE IF EXISTS verifier_modifiable;
DROP PROCEDURE IF EXISTS prochain_numero;

DROP TRIGGER IF EXISTS document_bu;
DROP TRIGGER IF EXISTS document_bd;
DROP TRIGGER IF EXISTS facture_bi;
DROP TRIGGER IF EXISTS facture_bu;
DROP TRIGGER IF EXISTS facture_bd;
DROP TRIGGER IF EXISTS section_bi;
DROP TRIGGER IF EXISTS section_bu;
DROP TRIGGER IF EXISTS section_bd;
DROP TRIGGER IF EXISTS ligne_document_bi;
DROP TRIGGER IF EXISTS ligne_document_bu;
DROP TRIGGER IF EXISTS ligne_document_bd;
DROP TRIGGER IF EXISTS ligne_main_doeuvre_bi;
DROP TRIGGER IF EXISTS ligne_main_doeuvre_bu;
DROP TRIGGER IF EXISTS ligne_main_doeuvre_bd;



DELIMITER $$
CREATE PROCEDURE verifier_modifiable(IN p INT)
BEGIN
  IF EXISTS (SELECT 1 FROM document WHERE iddoc=p AND type_doc IN ('FACTURE','AVOIR') AND statut<>'brouillon') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Facture emise : contenu non modifiable';
  END IF;
END$$
CREATE TRIGGER document_bu BEFORE UPDATE ON document FOR EACH ROW
BEGIN
  IF OLD.type_doc IN ('FACTURE','AVOIR') AND OLD.statut<>'brouillon'
     AND (NEW.statut='brouillon' OR NOT (NEW.iddoc <=> OLD.iddoc) OR NOT (NEW.num <=> OLD.num) OR NOT (NEW.type_doc <=> OLD.type_doc) OR NOT (NEW.datecreation <=> OLD.datecreation) OR NOT (NEW.remise_pct <=> OLD.remise_pct) OR NOT (NEW.remise_montant <=> OLD.remise_montant) OR NOT (NEW.exonere <=> OLD.exonere) OR NOT (NEW.motif_exoneration <=> OLD.motif_exoneration) OR NOT (NEW.code <=> OLD.code) OR NOT (NEW.idvtva <=> OLD.idvtva) OR NOT (NEW.id_ad_facturation <=> OLD.id_ad_facturation) OR NOT (NEW.id_ad_lieu_execution <=> OLD.id_ad_lieu_execution)) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Facture emise : modification interdite';
  END IF;
END$$
CREATE TRIGGER document_bd BEFORE DELETE ON document FOR EACH ROW
BEGIN
  CALL verifier_modifiable(OLD.iddoc);
END$$
CREATE TRIGGER facture_bi BEFORE INSERT ON facture FOR EACH ROW
BEGIN
  CALL verifier_modifiable(NEW.iddoc);
END$$
CREATE TRIGGER facture_bu BEFORE UPDATE ON facture FOR EACH ROW
BEGIN
  CALL verifier_modifiable(OLD.iddoc);
  CALL verifier_modifiable(NEW.iddoc);
END$$
CREATE TRIGGER facture_bd BEFORE DELETE ON facture FOR EACH ROW
BEGIN
  CALL verifier_modifiable(OLD.iddoc);
END$$
CREATE TRIGGER section_bi BEFORE INSERT ON section FOR EACH ROW
BEGIN
  CALL verifier_modifiable(NEW.iddoc);
END$$
CREATE TRIGGER section_bu BEFORE UPDATE ON section FOR EACH ROW
BEGIN
  CALL verifier_modifiable(OLD.iddoc);
  CALL verifier_modifiable(NEW.iddoc);
END$$
CREATE TRIGGER section_bd BEFORE DELETE ON section FOR EACH ROW
BEGIN
  CALL verifier_modifiable(OLD.iddoc);
END$$
CREATE TRIGGER ligne_document_bi BEFORE INSERT ON ligne_document FOR EACH ROW
BEGIN
  CALL verifier_modifiable((SELECT iddoc FROM section WHERE id_section=NEW.id_section));
END$$
CREATE TRIGGER ligne_document_bu BEFORE UPDATE ON ligne_document FOR EACH ROW
BEGIN
  CALL verifier_modifiable((SELECT iddoc FROM section WHERE id_section=OLD.id_section));
  CALL verifier_modifiable((SELECT iddoc FROM section WHERE id_section=NEW.id_section));
END$$
CREATE TRIGGER ligne_document_bd BEFORE DELETE ON ligne_document FOR EACH ROW
BEGIN
  CALL verifier_modifiable((SELECT iddoc FROM section WHERE id_section=OLD.id_section));
END$$
CREATE TRIGGER ligne_main_doeuvre_bi BEFORE INSERT ON ligne_main_doeuvre FOR EACH ROW
BEGIN
  CALL verifier_modifiable((SELECT iddoc FROM section WHERE id_section=NEW.id_section));
END$$
CREATE TRIGGER ligne_main_doeuvre_bu BEFORE UPDATE ON ligne_main_doeuvre FOR EACH ROW
BEGIN
  CALL verifier_modifiable((SELECT iddoc FROM section WHERE id_section=OLD.id_section));
  CALL verifier_modifiable((SELECT iddoc FROM section WHERE id_section=NEW.id_section));
END$$
CREATE TRIGGER ligne_main_doeuvre_bd BEFORE DELETE ON ligne_main_doeuvre FOR EACH ROW
BEGIN
  CALL verifier_modifiable((SELECT iddoc FROM section WHERE id_section=OLD.id_section));
END$$
-- Numerotation sans trou : a appeler dans une transaction
CREATE PROCEDURE prochain_numero(IN p_type VARCHAR(3), IN p_annee INT, OUT p_num VARCHAR(20))
BEGIN
  DECLARE n INT;
  INSERT INTO compteur(type_document,annee) VALUES (p_type,p_annee)
  ON DUPLICATE KEY UPDATE dernier_num=dernier_num;
  SELECT dernier_num+1 INTO n FROM compteur WHERE type_document=p_type AND annee=p_annee FOR UPDATE;
  UPDATE compteur SET dernier_num=n WHERE type_document=p_type AND annee=p_annee;
  SET p_num=CONCAT(p_type,'-',p_annee,'-',LPAD(n,4,'0'));
END$$
CREATE PROCEDURE creer_index_si_absent(
  IN p_table VARCHAR(64),
  IN p_index VARCHAR(64),
  IN p_colonnes VARCHAR(255)
)
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM information_schema.statistics
    WHERE table_schema = DATABASE()
      AND table_name = p_table
      AND index_name = p_index
  ) THEN
    SET @ddl = CONCAT('CREATE INDEX ', p_index, ' ON ', p_table, ' (', p_colonnes, ')');
    PREPARE stmt FROM @ddl;
    EXECUTE stmt;
    DEALLOCATE PREPARE stmt;
  END IF;
END$$

DELIMITER ;
 
CALL creer_index_si_absent('client',   'idx_client_archive_nom_tel',   'archive, nom, num_tel');
CALL creer_index_si_absent('document', 'idx_document_type_statut_date', 'type_doc, statut, datecreation');
CALL creer_index_si_absent('article',  'idx_article_famille_prix',      'idfamille, prix_unitaire_ht');
DROP PROCEDURE IF EXISTS creer_index_si_absent;
