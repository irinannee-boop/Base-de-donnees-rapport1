-- 07 : un numero attribue ne peut ni changer, ni disparaitre (EBD-05 / RG-14, numerotation sans trou)
-- Version rejouable de "INTERDICTION DE LA SUPPRSSION DE DOCUMENT.sql" (meme logique) :
--  * DROP TRIGGER IF EXISTS ajoute (sinon "Trigger already exists" au 2e lancement) ;
--  * 'show create trigger protection_facture' retire (ce trigger n'existe pas -> erreur 1360).
-- Ce fichier remplace aussi "NUMEROTATION SANS TROU.sql", qui n'en etait qu'un doublon partiel.
-- A lancer apres 01, 02, 03 et 04.
USE projet_devis_test;

DROP TRIGGER IF EXISTS proteger_numero_document;
DROP TRIGGER IF EXISTS interdire_suppression_document;

DELIMITER $$

CREATE TRIGGER proteger_numero_document BEFORE UPDATE ON document FOR EACH ROW
BEGIN
  IF OLD.num IS NOT NULL AND (NEW.num IS NULL OR NEW.num <> OLD.num) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Modification du numero interdite';
  END IF;
END$$

CREATE TRIGGER interdire_suppression_document BEFORE DELETE ON document FOR EACH ROW
BEGIN
  IF OLD.num IS NOT NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Suppression du document numerote interdite';
  END IF;
END$$

DELIMITER ;
