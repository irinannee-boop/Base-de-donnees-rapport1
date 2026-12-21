-- 05 : journal d'audit (RG-20 : qui / quoi / quand)
-- Version corrigee de "ENREGISTREMENT AUTOMATIQUE.sql" (SALLA) : meme idee, mais avec les vrais
-- noms de tables et de colonnes du schema (ligne_document, ligne_main_doeuvre, journal_audit).
-- A lancer apres 01, 02, 03 et 04.
-- L'application doit executer  SET @id_utilisateur = <id de l'utilisateur connecte>;  a chaque connexion.
USE projet_devis_test;

DROP TRIGGER IF EXISTS audit_ligne_document_ai;
DROP TRIGGER IF EXISTS audit_ligne_document_au;
DROP TRIGGER IF EXISTS audit_ligne_document_ad;
DROP TRIGGER IF EXISTS audit_main_doeuvre_ai;
DROP TRIGGER IF EXISTS audit_main_doeuvre_au;
DROP TRIGGER IF EXISTS audit_main_doeuvre_ad;
DROP TRIGGER IF EXISTS audit_document_au;
DROP TRIGGER IF EXISTS audit_reglement_ai;

DELIMITER $$

-- ---- lignes de fournitures --------------------------------------------------
CREATE TRIGGER audit_ligne_document_ai AFTER INSERT ON ligne_document FOR EACH ROW
BEGIN
  IF @id_utilisateur IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Audit : @id_utilisateur non defini';
  END IF;
  INSERT INTO journal_audit(action, nom_table, id_enregistrement, ancienne_valeur, nouvelle_valeur, id_utilisateur)
  VALUES ('INSERT', 'ligne_document', NEW.id_ligne_document, NULL,
          CONCAT('ref=', NEW.ref, ', quantite=', NEW.quantite, ', prix=', NEW.prix_unitaire, ', section=', NEW.id_section),
          @id_utilisateur);
END$$

CREATE TRIGGER audit_ligne_document_au AFTER UPDATE ON ligne_document FOR EACH ROW
BEGIN
  IF @id_utilisateur IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Audit : @id_utilisateur non defini';
  END IF;
  INSERT INTO journal_audit(action, nom_table, id_enregistrement, ancienne_valeur, nouvelle_valeur, id_utilisateur)
  VALUES ('UPDATE', 'ligne_document', NEW.id_ligne_document,
          CONCAT('ref=', OLD.ref, ', quantite=', OLD.quantite, ', prix=', OLD.prix_unitaire),
          CONCAT('ref=', NEW.ref, ', quantite=', NEW.quantite, ', prix=', NEW.prix_unitaire),
          @id_utilisateur);
END$$

CREATE TRIGGER audit_ligne_document_ad AFTER DELETE ON ligne_document FOR EACH ROW
BEGIN
  IF @id_utilisateur IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Audit : @id_utilisateur non defini';
  END IF;
  INSERT INTO journal_audit(action, nom_table, id_enregistrement, ancienne_valeur, nouvelle_valeur, id_utilisateur)
  VALUES ('DELETE', 'ligne_document', OLD.id_ligne_document,
          CONCAT('ref=', OLD.ref, ', quantite=', OLD.quantite, ', prix=', OLD.prix_unitaire, ', section=', OLD.id_section),
          NULL, @id_utilisateur);
END$$

-- ---- lignes de main-d'oeuvre ---------------------------------------------------
CREATE TRIGGER audit_main_doeuvre_ai AFTER INSERT ON ligne_main_doeuvre FOR EACH ROW
BEGIN
  IF @id_utilisateur IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Audit : @id_utilisateur non defini';
  END IF;
  INSERT INTO journal_audit(action, nom_table, id_enregistrement, ancienne_valeur, nouvelle_valeur, id_utilisateur)
  VALUES ('INSERT', 'ligne_main_doeuvre', NEW.id_main_doeuvre, NULL,
          CONCAT('personnes=', NEW.nombre_de_main_doeuvre, ', jours=', NEW.nombre_de_jour, ', prix_jour=', NEW.prix_journalier),
          @id_utilisateur);
END$$

CREATE TRIGGER audit_main_doeuvre_au AFTER UPDATE ON ligne_main_doeuvre FOR EACH ROW
BEGIN
  IF @id_utilisateur IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Audit : @id_utilisateur non defini';
  END IF;
  INSERT INTO journal_audit(action, nom_table, id_enregistrement, ancienne_valeur, nouvelle_valeur, id_utilisateur)
  VALUES ('UPDATE', 'ligne_main_doeuvre', NEW.id_main_doeuvre,
          CONCAT('personnes=', OLD.nombre_de_main_doeuvre, ', jours=', OLD.nombre_de_jour, ', prix_jour=', OLD.prix_journalier),
          CONCAT('personnes=', NEW.nombre_de_main_doeuvre, ', jours=', NEW.nombre_de_jour, ', prix_jour=', NEW.prix_journalier),
          @id_utilisateur);
END$$

CREATE TRIGGER audit_main_doeuvre_ad AFTER DELETE ON ligne_main_doeuvre FOR EACH ROW
BEGIN
  IF @id_utilisateur IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Audit : @id_utilisateur non defini';
  END IF;
  INSERT INTO journal_audit(action, nom_table, id_enregistrement, ancienne_valeur, nouvelle_valeur, id_utilisateur)
  VALUES ('DELETE', 'ligne_main_doeuvre', OLD.id_main_doeuvre,
          CONCAT('personnes=', OLD.nombre_de_main_doeuvre, ', jours=', OLD.nombre_de_jour, ', prix_jour=', OLD.prix_journalier),
          NULL, @id_utilisateur);
END$$

-- ---- AJOUT : emission / changement de statut d'un document ---------------------
CREATE TRIGGER audit_document_au AFTER UPDATE ON document FOR EACH ROW
BEGIN
  IF NOT (NEW.statut <=> OLD.statut) OR NOT (NEW.num <=> OLD.num) THEN
    IF @id_utilisateur IS NULL THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Audit : @id_utilisateur non defini';
    END IF;
    INSERT INTO journal_audit(action, nom_table, id_enregistrement, ancienne_valeur, nouvelle_valeur, id_utilisateur)
    VALUES (IF(OLD.num IS NULL AND NEW.num IS NOT NULL, 'EMISSION', 'UPDATE'), 'document', NEW.iddoc,
            CONCAT('num=', IFNULL(OLD.num, 'NULL'), ', statut=', OLD.statut),
            CONCAT('num=', IFNULL(NEW.num, 'NULL'), ', statut=', NEW.statut),
            @id_utilisateur);
  END IF;
END$$

-- ---- AJOUT : chaque reglement saisi --------------------------------------------
CREATE TRIGGER audit_reglement_ai AFTER INSERT ON reglement FOR EACH ROW
BEGIN
  IF @id_utilisateur IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Audit : @id_utilisateur non defini';
  END IF;
  INSERT INTO journal_audit(action, nom_table, id_enregistrement, ancienne_valeur, nouvelle_valeur, id_utilisateur)
  VALUES ('INSERT', 'reglement', NEW.id_reglement, NULL,
          CONCAT('facture=', NEW.iddoc, ', montant=', NEW.montant, ', mode=', NEW.mode_reglement),
          @id_utilisateur);
END$$

DELIMITER ;
