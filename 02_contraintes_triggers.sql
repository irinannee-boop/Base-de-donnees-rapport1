-- 02 (MySQL 8) : apres le 01
USE projet_devis_test;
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
DELIMITER ;
