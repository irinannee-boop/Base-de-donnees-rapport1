-- 09 : fonctions et procedures utilisees par l'application (a charger apres 07_roles_securite.sql)
--  * montant en lettres (EF-06, CT-02)          : nombre_en_lettres, montant_en_lettres
--  * conversion devis accepte -> facture (EF-10) : convertir_devis_en_facture
--  * facture d'avoir (EF-11)                    : creer_avoir
--  * duplication d'un devis (EF-13)             : dupliquer_devis
--  * expiration automatique des devis (EF-09)   : expirer_devis
-- Tout se fait dans la base : l'application ne fait qu'appeler ces routines.
-- Rejouable : chaque routine est supprimee puis recreee.
USE projet_devis_test;

DROP FUNCTION IF EXISTS mot_0_19;
DROP FUNCTION IF EXISTS lettres_0_99;
DROP FUNCTION IF EXISTS lettres_0_999;
DROP FUNCTION IF EXISTS nombre_en_lettres;
DROP FUNCTION IF EXISTS montant_en_lettres;
DROP PROCEDURE IF EXISTS convertir_devis_en_facture;
DROP PROCEDURE IF EXISTS creer_avoir;
DROP PROCEDURE IF EXISTS dupliquer_devis;
DROP PROCEDURE IF EXISTS copier_contenu;
DROP PROCEDURE IF EXISTS expirer_devis;

DELIMITER $$
-- ============================================================================
-- Montant en lettres : orthographe francaise traditionnelle (cahier des charges, section 8)
--   vingt et un, quatre-vingts mais quatre-vingt-un, deux cents mais deux cent un,
--   mille invariable, millions au pluriel.
-- p_pluriel = 1 si « cent » et « quatre-vingt » peuvent prendre un s (fin de nombre,
-- ou devant million / milliard) ; 0 devant « mille » (deux cent mille, quatre-vingt mille).
-- ============================================================================
-- (MySQL interdit les fonctions recursives : d'ou la petite fonction mot_0_19)
CREATE FUNCTION mot_0_19(k INT) RETURNS VARCHAR(20) DETERMINISTIC NO SQL
  RETURN ELT(k + 1, 'zéro','un','deux','trois','quatre','cinq','six','sept','huit','neuf','dix',
                    'onze','douze','treize','quatorze','quinze','seize','dix-sept','dix-huit','dix-neuf')$$

CREATE FUNCTION lettres_0_99(n INT, p_pluriel BOOLEAN) RETURNS VARCHAR(100) DETERMINISTIC NO SQL
BEGIN
  DECLARE d INT DEFAULT n DIV 10;
  DECLARE u INT DEFAULT n MOD 10;
  IF n < 20 THEN RETURN mot_0_19(n); END IF;
  IF d = 7 THEN RETURN IF(u = 1, 'soixante et onze', CONCAT('soixante-', mot_0_19(10 + u))); END IF;
  IF d = 8 THEN
    RETURN IF(u = 0, IF(p_pluriel, 'quatre-vingts', 'quatre-vingt'), CONCAT('quatre-vingt-', mot_0_19(u)));
  END IF;
  IF d = 9 THEN RETURN CONCAT('quatre-vingt-', mot_0_19(10 + u)); END IF;
  RETURN CONCAT(ELT(d - 1, 'vingt','trente','quarante','cinquante','soixante'),
                CASE u WHEN 0 THEN '' WHEN 1 THEN ' et un' ELSE CONCAT('-', mot_0_19(u)) END);
END$$

CREATE FUNCTION lettres_0_999(n INT, p_pluriel BOOLEAN) RETURNS VARCHAR(150) DETERMINISTIC NO SQL
BEGIN
  DECLARE c INT DEFAULT n DIV 100;
  DECLARE r INT DEFAULT n MOD 100;
  DECLARE txt VARCHAR(150) DEFAULT '';
  IF c = 1 THEN SET txt = 'cent';
  ELSEIF c > 1 THEN SET txt = CONCAT(mot_0_19(c), ' cent', IF(r = 0 AND p_pluriel, 's', ''));
  END IF;
  IF r > 0 OR c = 0 THEN
    SET txt = TRIM(CONCAT(txt, ' ', lettres_0_99(r, p_pluriel)));
  END IF;
  RETURN txt;
END$$

CREATE FUNCTION nombre_en_lettres(m DECIMAL(15,0)) RETURNS VARCHAR(400) DETERMINISTIC NO SQL
BEGIN
  DECLARE n BIGINT DEFAULT m;
  DECLARE mds INT DEFAULT n DIV 1000000000;
  DECLARE mns INT DEFAULT (n DIV 1000000) MOD 1000;
  DECLARE mil INT DEFAULT (n DIV 1000) MOD 1000;
  DECLARE rst INT DEFAULT n MOD 1000;
  DECLARE txt VARCHAR(400) DEFAULT '';
  IF n = 0 THEN RETURN 'zéro'; END IF;
  IF mds > 0 THEN SET txt = CONCAT(lettres_0_999(mds, 1), ' milliard', IF(mds > 1, 's', '')); END IF;
  IF mns > 0 THEN SET txt = CONCAT(txt, ' ', lettres_0_999(mns, 1), ' million', IF(mns > 1, 's', '')); END IF;
  IF mil = 1 THEN SET txt = CONCAT(txt, ' mille');
  ELSEIF mil > 1 THEN SET txt = CONCAT(txt, ' ', lettres_0_999(mil, 0), ' mille');
  END IF;
  IF rst > 0 THEN SET txt = CONCAT(txt, ' ', lettres_0_999(rst, 1)); END IF;
  RETURN TRIM(txt);
END$$

-- « ... francs CFA » ; « de » apres un nombre rond de millions (deux millions de francs CFA)
CREATE FUNCTION montant_en_lettres(m DECIMAL(15,0)) RETURNS VARCHAR(420) DETERMINISTIC NO SQL
BEGIN
  DECLARE txt VARCHAR(400) DEFAULT nombre_en_lettres(m);
  RETURN CONCAT(txt,
                IF(txt REGEXP '(million|milliard)s?$', ' de', ''),
                IF(m > 1, ' francs CFA', ' franc CFA'));
END$$

-- ============================================================================
-- Copie des parties et des lignes d'un document vers un autre (utilisee ci-dessous)
-- ============================================================================
CREATE PROCEDURE copier_contenu(IN p_source INT, IN p_cible INT)
BEGIN
  INSERT INTO section (num_section, nom_section, iddoc)
  SELECT num_section, nom_section, p_cible FROM section WHERE iddoc = p_source ORDER BY num_section;

  INSERT INTO ligne_document (quantite, prix_unitaire, id_section, ref, num_ligne)
  SELECT l.quantite, l.prix_unitaire, sc.id_section, l.ref, l.num_ligne
  FROM ligne_document l
  JOIN section ss ON ss.id_section = l.id_section AND ss.iddoc = p_source
  JOIN section sc ON sc.iddoc = p_cible AND sc.num_section = ss.num_section
  ORDER BY ss.num_section, l.num_ligne, l.id_ligne_document;

  INSERT INTO ligne_main_doeuvre (nombre_de_main_doeuvre, nombre_de_jour, prix_journalier, id_section, id_servise, num_ligne)
  SELECT m.nombre_de_main_doeuvre, m.nombre_de_jour, m.prix_journalier, sc.id_section, m.id_servise, m.num_ligne
  FROM ligne_main_doeuvre m
  JOIN section ss ON ss.id_section = m.id_section AND ss.iddoc = p_source
  JOIN section sc ON sc.iddoc = p_cible AND sc.num_section = ss.num_section
  ORDER BY ss.num_section, m.num_ligne, m.id_main_doeuvre;
END$$

-- ============================================================================
-- EF-10 / RG-13 : un devis ACCEPTE devient une facture brouillon, sans ressaisie
-- (memes client, adresses, remise, TVA, parties et lignes ; prix du devis conserves).
-- Un devis deja facture (facture non annulee) est refuse : pas de double facturation.
-- ============================================================================
CREATE PROCEDURE convertir_devis_en_facture(IN p_devis INT, OUT p_facture INT)
BEGIN
  DECLARE v_statut VARCHAR(25);
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  START TRANSACTION;
  SELECT statut INTO v_statut FROM document WHERE iddoc = p_devis AND type_doc = 'DEVIS' FOR UPDATE;
  IF v_statut IS NULL OR v_statut <> 'accepte' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Seul un devis accepte peut etre converti en facture';
  END IF;
  IF EXISTS (SELECT 1 FROM facture f JOIN document d ON d.iddoc = f.iddoc
             WHERE f.id_devis = p_devis AND d.statut <> 'annulee_par_avoir') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ce devis a deja une facture';
  END IF;
  INSERT INTO document (type_doc, statut, remise_pct, remise_montant, exonere, motif_exoneration,
                        code, idvtva, id_ad_facturation, id_ad_lieu_execution)
  SELECT 'FACTURE', 'brouillon', remise_pct, remise_montant, exonere, motif_exoneration,
         code, idvtva, id_ad_facturation, id_ad_lieu_execution
  FROM document WHERE iddoc = p_devis;
  SET p_facture = LAST_INSERT_ID();
  INSERT INTO facture (iddoc, date_echeance, id_devis) VALUES (p_facture, CURRENT_DATE + INTERVAL 30 DAY, p_devis);
  CALL copier_contenu(p_devis, p_facture);
  COMMIT;
END$$

-- ============================================================================
-- EF-11 : facture d'avoir (brouillon) qui reprend la facture d'origine emise.
-- On peut ensuite reduire les quantites (avoir partiel) avant de l'emettre ;
-- emettre_document verifie que le total des avoirs ne depasse pas la facture.
-- ============================================================================
CREATE PROCEDURE creer_avoir(IN p_facture INT, IN p_motif VARCHAR(255), OUT p_avoir INT)
BEGIN
  DECLARE v_statut VARCHAR(25);
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  IF p_motif IS NULL OR TRIM(p_motif) = '' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Avoir : le motif est obligatoire';
  END IF;
  START TRANSACTION;
  SELECT statut INTO v_statut FROM document WHERE iddoc = p_facture AND type_doc = 'FACTURE' FOR UPDATE;
  IF v_statut IS NULL OR v_statut IN ('brouillon', 'annulee_par_avoir') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Avoir : la facture doit etre emise et non annulee';
  END IF;
  INSERT INTO document (type_doc, statut, remise_pct, remise_montant, exonere, motif_exoneration,
                        code, idvtva, id_ad_facturation, id_ad_lieu_execution)
  SELECT 'AVOIR', 'brouillon', remise_pct, remise_montant, exonere, motif_exoneration,
         code, idvtva, id_ad_facturation, id_ad_lieu_execution
  FROM document WHERE iddoc = p_facture;
  SET p_avoir = LAST_INSERT_ID();
  INSERT INTO facture (iddoc, date_echeance, id_facture_origine, motif_avoir)
  VALUES (p_avoir, CURRENT_DATE, p_facture, TRIM(p_motif));
  CALL copier_contenu(p_facture, p_avoir);
  COMMIT;
END$$

-- ============================================================================
-- EF-13 : duplication d'un devis (quel que soit son statut) en un nouveau brouillon
-- ============================================================================
CREATE PROCEDURE dupliquer_devis(IN p_devis INT, OUT p_nouveau INT)
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  IF NOT EXISTS (SELECT 1 FROM document WHERE iddoc = p_devis AND type_doc = 'DEVIS') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ce document n''est pas un devis';
  END IF;
  START TRANSACTION;
  INSERT INTO document (type_doc, statut, remise_pct, remise_montant, exonere, motif_exoneration,
                        code, idvtva, id_ad_facturation, id_ad_lieu_execution)
  SELECT 'DEVIS', 'brouillon', remise_pct, remise_montant, exonere, motif_exoneration,
         code, idvtva, id_ad_facturation, id_ad_lieu_execution
  FROM document WHERE iddoc = p_devis;
  SET p_nouveau = LAST_INSERT_ID();
  INSERT INTO devis (iddoc, date_validite) VALUES (p_nouveau, CURRENT_DATE + INTERVAL 30 DAY);
  CALL copier_contenu(p_devis, p_nouveau);
  COMMIT;
END$$

-- ============================================================================
-- EF-09 / RG-11 : un devis envoye dont la date de validite est passee devient « expire ».
-- Appelee par l'application a chaque affichage de la liste des devis.
-- ============================================================================
CREATE PROCEDURE expirer_devis()
BEGIN
  UPDATE document d JOIN devis v ON v.iddoc = d.iddoc
  SET d.statut = 'expire'
  WHERE d.type_doc = 'DEVIS' AND d.statut = 'envoye' AND v.date_validite < CURRENT_DATE;
END$$
DELIMITER ;

-- ============================================================================
-- Droits (roles de 07_roles_securite.sql ; role_admin a deja tous les droits)
-- ============================================================================
GRANT EXECUTE ON FUNCTION  projet_devis_test.montant_en_lettres         TO 'role_commercial', 'role_comptable';
GRANT EXECUTE ON FUNCTION  projet_devis_test.nombre_en_lettres          TO 'role_commercial', 'role_comptable';
GRANT EXECUTE ON PROCEDURE projet_devis_test.dupliquer_devis            TO 'role_commercial';
GRANT EXECUTE ON PROCEDURE projet_devis_test.expirer_devis              TO 'role_commercial', 'role_comptable';
GRANT EXECUTE ON PROCEDURE projet_devis_test.convertir_devis_en_facture TO 'role_comptable';
GRANT EXECUTE ON PROCEDURE projet_devis_test.creer_avoir                TO 'role_comptable';

-- ============================================================================
-- Tests (un bon cas accepte, un mauvais refuse)
-- ============================================================================
-- CT-02 : les 14 valeurs du cahier des charges, plus 70 et 90 ; resultat attendu : 16 lignes « OK »
SELECT n, nombre_en_lettres(n) AS en_lettres, IF(nombre_en_lettres(n) = attendu, 'OK', 'ERREUR') AS ct02
FROM (SELECT 21 n, 'vingt et un' attendu UNION ALL SELECT 201, 'deux cent un'
      UNION ALL SELECT 71, 'soixante et onze' UNION ALL SELECT 80000, 'quatre-vingt mille'
      UNION ALL SELECT 80, 'quatre-vingts' UNION ALL SELECT 180000, 'cent quatre-vingt mille'
      UNION ALL SELECT 81, 'quatre-vingt-un' UNION ALL SELECT 200000, 'deux cent mille'
      UNION ALL SELECT 91, 'quatre-vingt-onze' UNION ALL SELECT 1988000, 'un million neuf cent quatre-vingt-huit mille'
      UNION ALL SELECT 180, 'cent quatre-vingts' UNION ALL SELECT 2000000, 'deux millions'
      UNION ALL SELECT 200, 'deux cents' UNION ALL SELECT 5594500, 'cinq millions cinq cent quatre-vingt-quatorze mille cinq cents'
      UNION ALL SELECT 70, 'soixante-dix' UNION ALL SELECT 90, 'quatre-vingt-dix') ct;
-- CT-01 en lettres : huit cent quatre-vingt-quatorze mille dix-sept francs CFA
SELECT montant_en_lettres(894017) AS ct01_en_lettres;
