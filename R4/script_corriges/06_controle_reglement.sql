-- 06 : controle des reglements (RG-18 : la somme des reglements ne depasse jamais le TTC de la facture)
-- Version corrigee de "VERIFICTION DU PAEMENT.sql" (SALLA) : le controle se fait sur la table
-- reglement (a l'enregistrement d'un paiement), et le TTC vient de la vue v_totaux_document (script 03).
-- A lancer apres 01, 02, 03 et 04.
USE projet_devis_test;

DROP TRIGGER IF EXISTS reglement_bi;
DROP TRIGGER IF EXISTS reglement_bu;

DELIMITER $$

CREATE TRIGGER reglement_bi BEFORE INSERT ON reglement FOR EACH ROW
BEGIN
  DECLARE v_ttc DECIMAL(14,0);
  DECLARE v_deja DECIMAL(14,0);
  SELECT ttc INTO v_ttc FROM v_totaux_document WHERE iddoc = NEW.iddoc AND statut <> 'brouillon';
  IF v_ttc IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Reglement : la facture doit etre emise';
  END IF;
  SELECT COALESCE(SUM(montant), 0) INTO v_deja FROM reglement WHERE iddoc = NEW.iddoc;
  IF v_deja + NEW.montant > v_ttc THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Reglement : le total regle depasserait le TTC de la facture';
  END IF;
END$$

CREATE TRIGGER reglement_bu BEFORE UPDATE ON reglement FOR EACH ROW
BEGIN
  DECLARE v_ttc DECIMAL(14,0);
  DECLARE v_deja DECIMAL(14,0);
  SELECT ttc INTO v_ttc FROM v_totaux_document WHERE iddoc = NEW.iddoc AND statut <> 'brouillon';
  IF v_ttc IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Reglement : la facture doit etre emise';
  END IF;
  SELECT COALESCE(SUM(montant), 0) INTO v_deja FROM reglement
   WHERE iddoc = NEW.iddoc AND id_reglement <> OLD.id_reglement;
  IF v_deja + NEW.montant > v_ttc THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Reglement : le total regle depasserait le TTC de la facture';
  END IF;
END$$

DELIMITER ;
