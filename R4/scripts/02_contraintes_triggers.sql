
USE projet_devis_test;

DROP PROCEDURE IF EXISTS verifier_modifiable;
DROP PROCEDURE IF EXISTS prochain_numero;
DROP PROCEDURE IF EXISTS journaliser;
DROP TRIGGER IF EXISTS document_bi;
DROP TRIGGER IF EXISTS verifier_paiement_bi;
DROP TRIGGER IF EXISTS audit_document_ai;
DROP TRIGGER IF EXISTS audit_document_au;
DROP TRIGGER IF EXISTS audit_ligne_ai;
DROP TRIGGER IF EXISTS audit_ligne_au;
DROP TRIGGER IF EXISTS audit_ligne_bd;
DROP TRIGGER IF EXISTS audit_mo_ai;
DROP TRIGGER IF EXISTS audit_mo_au;
DROP TRIGGER IF EXISTS audit_mo_bd;
DROP TRIGGER IF EXISTS audit_reglement_ai;

DROP TRIGGER IF EXISTS document_bu;
DROP TRIGGER IF EXISTS reglement_bu;
DROP TRIGGER IF EXISTS reglement_bd;
DROP TRIGGER IF EXISTS reglement_statut_ai;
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
-- Auteur du document : l'utilisateur de la session (SET @id_utilisateur = ...)
CREATE TRIGGER document_bi BEFORE INSERT ON document FOR EACH ROW
BEGIN
  IF NEW.num IS NOT NULL OR NEW.statut <> 'brouillon' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Un document nait en brouillon, sans numero';
  END IF;
  IF NEW.id_utilisateur IS NULL THEN
    SET NEW.id_utilisateur = @id_utilisateur;
  END IF;
END$$
CREATE TRIGGER document_bu BEFORE UPDATE ON document FOR EACH ROW
BEGIN
  IF OLD.num IS NOT NULL AND NOT (NEW.num <=> OLD.num) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Modification du numero interdite';
  END IF;
  IF OLD.type_doc IN ('FACTURE','AVOIR') AND OLD.statut<>'brouillon'
     AND (NEW.statut='brouillon' OR NOT (NEW.iddoc <=> OLD.iddoc) OR NOT (NEW.num <=> OLD.num) OR NOT (NEW.type_doc <=> OLD.type_doc) OR NOT (NEW.datecreation <=> OLD.datecreation) OR NOT (NEW.remise_pct <=> OLD.remise_pct) OR NOT (NEW.remise_montant <=> OLD.remise_montant) OR NOT (NEW.exonere <=> OLD.exonere) OR NOT (NEW.motif_exoneration <=> OLD.motif_exoneration) OR NOT (NEW.code <=> OLD.code) OR NOT (NEW.idvtva <=> OLD.idvtva) OR NOT (NEW.id_ad_facturation <=> OLD.id_ad_facturation) OR NOT (NEW.id_ad_lieu_execution <=> OLD.id_ad_lieu_execution) OR NOT (NEW.date_emission <=> OLD.date_emission) OR NOT (NEW.id_utilisateur <=> OLD.id_utilisateur)) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Facture emise : modification interdite';
  END IF;
  IF OLD.num IS NOT NULL AND NEW.statut='brouillon' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Retour au brouillon interdit';
  END IF;
  -- Le statut d'une facture emise doit correspondre aux reglements et aux avoirs
  IF OLD.type_doc='FACTURE' AND OLD.statut<>'brouillon' AND NEW.statut<>OLD.statut THEN
    IF NOT EXISTS (SELECT 1 FROM v_reste_a_payer v WHERE v.iddoc=OLD.iddoc AND NEW.statut =
         CASE WHEN v.avoirs>=v.ttc THEN 'annulee_par_avoir'
              WHEN v.reste_a_payer=0 THEN 'payee'
              WHEN v.regle>0 THEN 'partiellement_payee'
              ELSE 'emise' END) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Statut incoherent avec les reglements';
    END IF;
  END IF;
  IF OLD.type_doc='AVOIR' AND OLD.statut<>'brouillon' AND NEW.statut<>OLD.statut THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Avoir emis : statut non modifiable';
  END IF;
END$$
CREATE TRIGGER document_bd BEFORE DELETE ON document FOR EACH ROW
BEGIN
  IF OLD.num IS NOT NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Document numerote : suppression interdite (numerotation sans trou)';
  END IF;
  CALL journaliser('SUPPRESSION','document',OLD.iddoc,CONCAT('statut=',OLD.statut),NULL,@id_utilisateur);
  CALL verifier_modifiable(OLD.iddoc);
END$$
CREATE TRIGGER facture_bi BEFORE INSERT ON facture FOR EACH ROW
BEGIN
  IF NEW.id_devis IS NOT NULL AND NOT EXISTS
     (SELECT 1 FROM document WHERE iddoc=NEW.id_devis AND statut='accepte') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Seul un devis accepte peut etre facture';
  END IF;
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
  IF NEW.num_ligne IS NULL THEN
    SET NEW.num_ligne = (SELECT COALESCE(MAX(num_ligne),0)+1 FROM ligne_document WHERE id_section=NEW.id_section);
  END IF;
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
  IF NEW.num_ligne IS NULL THEN
    SET NEW.num_ligne = (SELECT COALESCE(MAX(num_ligne),0)+1 FROM ligne_main_doeuvre WHERE id_section=NEW.id_section);
  END IF;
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

-- ============================================================================
-- Reglement : jamais plus que le reste a payer (RG-18)
-- ============================================================================
DELIMITER $$
CREATE TRIGGER verifier_paiement_bi BEFORE INSERT ON reglement FOR EACH ROW
BEGIN
  DECLARE v_id INT; DECLARE v_reste DECIMAL(14,0);
  SELECT iddoc INTO v_id FROM document WHERE iddoc = NEW.iddoc FOR UPDATE;
  SELECT reste_a_payer INTO v_reste FROM v_reste_a_payer WHERE iddoc = NEW.iddoc;
  IF v_reste IS NULL OR NEW.montant > v_reste THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Paiement superieur au reste a payer';
  END IF;
END$$

-- ============================================================================
-- Journal d'audit (RG-20) : qui, quoi, quand.
-- L'application doit faire, a chaque connexion : SET @id_utilisateur = <id>;
-- ============================================================================
CREATE PROCEDURE journaliser(IN p_action VARCHAR(70), IN p_table VARCHAR(70), IN p_id INT,
                             IN p_ancien TEXT, IN p_nouveau TEXT, IN p_user INT)
BEGIN
  IF p_user IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Utilisateur non defini : SET @id_utilisateur = ...';
  END IF;
  INSERT INTO journal_audit (action, nom_table, id_enregistrement, ancienne_valeur, nouvelle_valeur, id_utilisateur)
  VALUES (p_action, p_table, p_id, p_ancien, p_nouveau, p_user);
END$$

CREATE TRIGGER audit_document_ai AFTER INSERT ON document FOR EACH ROW
BEGIN
  CALL journaliser('CREATION','document',NEW.iddoc,NULL,CONCAT(NEW.type_doc,' statut=',NEW.statut),@id_utilisateur);
END$$
CREATE TRIGGER audit_document_au AFTER UPDATE ON document FOR EACH ROW
BEGIN
  IF NOT (NEW.statut <=> OLD.statut) OR NOT (NEW.num <=> OLD.num) THEN
    CALL journaliser(IF(NEW.statut IN ('emise','envoye') AND OLD.statut='brouillon','EMISSION','MODIFICATION'),
      'document',NEW.iddoc,
      CONCAT('statut=',OLD.statut,' num=',IFNULL(OLD.num,'-')),
      CONCAT('statut=',NEW.statut,' num=',IFNULL(NEW.num,'-')),@id_utilisateur);
  END IF;
END$$

CREATE TRIGGER audit_ligne_ai AFTER INSERT ON ligne_document FOR EACH ROW
BEGIN
  CALL journaliser('AJOUT','ligne_document',NEW.id_ligne_document,NULL,
    CONCAT('ref=',NEW.ref,' qte=',NEW.quantite,' pu=',NEW.prix_unitaire),@id_utilisateur);
END$$
CREATE TRIGGER audit_ligne_au AFTER UPDATE ON ligne_document FOR EACH ROW
BEGIN
  CALL journaliser('MODIFICATION','ligne_document',NEW.id_ligne_document,
    CONCAT('qte=',OLD.quantite,' pu=',OLD.prix_unitaire),
    CONCAT('qte=',NEW.quantite,' pu=',NEW.prix_unitaire),@id_utilisateur);
END$$
CREATE TRIGGER audit_ligne_bd BEFORE DELETE ON ligne_document FOR EACH ROW
BEGIN
  CALL journaliser('SUPPRESSION','ligne_document',OLD.id_ligne_document,
    CONCAT('ref=',OLD.ref,' qte=',OLD.quantite,' pu=',OLD.prix_unitaire),NULL,@id_utilisateur);
END$$

CREATE TRIGGER audit_mo_ai AFTER INSERT ON ligne_main_doeuvre FOR EACH ROW
BEGIN
  CALL journaliser('AJOUT','ligne_main_doeuvre',NEW.id_main_doeuvre,NULL,
    CONCAT('jours=',NEW.nombre_de_jour,' pers=',NEW.nombre_de_main_doeuvre,' pj=',NEW.prix_journalier),@id_utilisateur);
END$$
CREATE TRIGGER audit_mo_au AFTER UPDATE ON ligne_main_doeuvre FOR EACH ROW
BEGIN
  CALL journaliser('MODIFICATION','ligne_main_doeuvre',NEW.id_main_doeuvre,
    CONCAT('jours=',OLD.nombre_de_jour,' pers=',OLD.nombre_de_main_doeuvre,' pj=',OLD.prix_journalier),
    CONCAT('jours=',NEW.nombre_de_jour,' pers=',NEW.nombre_de_main_doeuvre,' pj=',NEW.prix_journalier),@id_utilisateur);
END$$
CREATE TRIGGER audit_mo_bd BEFORE DELETE ON ligne_main_doeuvre FOR EACH ROW
BEGIN
  CALL journaliser('SUPPRESSION','ligne_main_doeuvre',OLD.id_main_doeuvre,
    CONCAT('jours=',OLD.nombre_de_jour,' pers=',OLD.nombre_de_main_doeuvre,' pj=',OLD.prix_journalier),NULL,@id_utilisateur);
END$$

CREATE TRIGGER audit_reglement_ai AFTER INSERT ON reglement FOR EACH ROW
BEGIN
  CALL journaliser('REGLEMENT','reglement',NEW.id_reglement,NULL,
    CONCAT('facture=',NEW.iddoc,' montant=',NEW.montant,' mode=',NEW.mode_reglement),NEW.id_utilisateur);
END$$
DELIMITER ;

-- Un reglement enregistre est definitif ; il met a jour le statut de la facture
DELIMITER $$
CREATE TRIGGER reglement_bu BEFORE UPDATE ON reglement FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Reglement non modifiable';
END$$
CREATE TRIGGER reglement_bd BEFORE DELETE ON reglement FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Reglement non supprimable';
END$$
CREATE TRIGGER reglement_statut_ai AFTER INSERT ON reglement FOR EACH ROW
BEGIN
  DECLARE v_reste DECIMAL(14,0);
  SELECT reste_a_payer INTO v_reste FROM v_reste_a_payer WHERE iddoc=NEW.iddoc;
  UPDATE document SET statut=IF(v_reste=0,'payee','partiellement_payee') WHERE iddoc=NEW.iddoc;
END$$
DELIMITER ;
