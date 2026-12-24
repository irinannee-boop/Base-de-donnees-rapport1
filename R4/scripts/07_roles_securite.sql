
-- Quatre roles SQL distincts ; l'application ne se connecte JAMAIS avec root.
-- Les mots de passe SQL ci-dessous sont fictifs : a changer avant tout deploiement.
USE projet_devis_test;

DROP PROCEDURE IF EXISTS chercher_utilisateur;
DELIMITER $$
-- Connexion de l'application : seule cette procedure lit la table utilisateur (hache inclus).
CREATE PROCEDURE chercher_utilisateur(IN p_nom VARCHAR(70))
BEGIN
  SELECT id_utilisateur, nom_utilisateur, role, mot_de_passe_hash
  FROM utilisateur
  WHERE nom_utilisateur = p_nom AND actif = TRUE;
END$$
DELIMITER ;

DROP ROLE IF EXISTS 'role_connexion', 'role_admin', 'role_commercial', 'role_comptable';
CREATE ROLE IF NOT EXISTS 'role_connexion', 'role_admin', 'role_commercial', 'role_comptable';

-- ---- role_connexion : verifier l'identifiant et le mot de passe, rien d'autre
GRANT EXECUTE ON PROCEDURE projet_devis_test.chercher_utilisateur TO 'role_connexion';

-- ---- role_admin : tout sur la base
GRANT ALL PRIVILEGES ON projet_devis_test.* TO 'role_admin';

-- ---- role_commercial : clients et devis ; il ne peut emettre qu'un DEVIS
GRANT SELECT ON projet_devis_test.entreprise          TO 'role_commercial';
GRANT SELECT ON projet_devis_test.famille             TO 'role_commercial';
GRANT SELECT ON projet_devis_test.article             TO 'role_commercial';
GRANT SELECT ON projet_devis_test.servises            TO 'role_commercial';
GRANT SELECT ON projet_devis_test.tva                 TO 'role_commercial';
GRANT SELECT ON projet_devis_test.facture             TO 'role_commercial';
GRANT SELECT ON projet_devis_test.v_totaux_document   TO 'role_commercial';
GRANT SELECT ON projet_devis_test.v_sous_totaux_section TO 'role_commercial';
GRANT SELECT, INSERT, UPDATE ON projet_devis_test.client          TO 'role_commercial';
GRANT SELECT, INSERT, UPDATE ON projet_devis_test.adresse_client  TO 'role_commercial';
-- num et date_emission : ecrits uniquement par les procedures d'emission
GRANT SELECT, INSERT, DELETE, UPDATE (type_doc, datecreation, statut, remise_pct, remise_montant, exonere,
              motif_exoneration, code, idvtva, id_ad_facturation, id_ad_lieu_execution)
  ON projet_devis_test.document TO 'role_commercial';
GRANT SELECT, INSERT, UPDATE, DELETE ON projet_devis_test.devis              TO 'role_commercial';
GRANT SELECT, INSERT, UPDATE, DELETE ON projet_devis_test.section            TO 'role_commercial';
GRANT SELECT, INSERT, UPDATE, DELETE ON projet_devis_test.ligne_document     TO 'role_commercial';
GRANT SELECT, INSERT, UPDATE, DELETE ON projet_devis_test.ligne_main_doeuvre TO 'role_commercial';
GRANT EXECUTE ON PROCEDURE projet_devis_test.emettre_devis TO 'role_commercial';

-- ---- role_comptable : factures, avoirs et reglements ; il ne peut emettre qu'une FACTURE ou un AVOIR
GRANT SELECT ON projet_devis_test.entreprise          TO 'role_comptable';
GRANT SELECT ON projet_devis_test.famille             TO 'role_comptable';
GRANT SELECT ON projet_devis_test.article             TO 'role_comptable';
GRANT SELECT ON projet_devis_test.servises            TO 'role_comptable';
GRANT SELECT ON projet_devis_test.tva                 TO 'role_comptable';
GRANT SELECT ON projet_devis_test.client              TO 'role_comptable';
GRANT SELECT ON projet_devis_test.adresse_client      TO 'role_comptable';
GRANT SELECT ON projet_devis_test.devis               TO 'role_comptable';
GRANT SELECT ON projet_devis_test.v_totaux_document   TO 'role_comptable';
GRANT SELECT ON projet_devis_test.v_sous_totaux_section TO 'role_comptable';
GRANT SELECT ON projet_devis_test.v_reste_a_payer     TO 'role_comptable';
-- num et date_emission : ecrits uniquement par les procedures d'emission
GRANT SELECT, INSERT, DELETE, UPDATE (type_doc, datecreation, statut, remise_pct, remise_montant, exonere,
              motif_exoneration, code, idvtva, id_ad_facturation, id_ad_lieu_execution)
  ON projet_devis_test.document TO 'role_comptable';
GRANT SELECT, INSERT, UPDATE, DELETE ON projet_devis_test.facture            TO 'role_comptable';
GRANT SELECT, INSERT, UPDATE, DELETE ON projet_devis_test.section            TO 'role_comptable';
GRANT SELECT, INSERT, UPDATE, DELETE ON projet_devis_test.ligne_document     TO 'role_comptable';
GRANT SELECT, INSERT, UPDATE, DELETE ON projet_devis_test.ligne_main_doeuvre TO 'role_comptable';
GRANT SELECT, INSERT, UPDATE, DELETE ON projet_devis_test.reglement          TO 'role_comptable';
-- Un reglement enregistre ne se corrige ni ne se supprime (on passe par un avoir) :
REVOKE UPDATE, DELETE ON projet_devis_test.reglement FROM 'role_comptable';
GRANT EXECUTE ON PROCEDURE projet_devis_test.emettre_facture TO 'role_comptable';

-- ---- Comptes de connexion (mots de passe SQL fictifs)
CREATE USER IF NOT EXISTS 'u_connexion'@'%'   IDENTIFIED BY 'Connexion_db#2026';
CREATE USER IF NOT EXISTS 'u_admin'@'%'       IDENTIFIED BY 'Admin_db#2026';
CREATE USER IF NOT EXISTS 'u_commercial'@'%'  IDENTIFIED BY 'Commercial_db#2026';
CREATE USER IF NOT EXISTS 'u_comptable'@'%'   IDENTIFIED BY 'Comptable_db#2026';
GRANT 'role_connexion'  TO 'u_connexion'@'%';
GRANT 'role_admin'      TO 'u_admin'@'%';
GRANT 'role_commercial' TO 'u_commercial'@'%';
GRANT 'role_comptable'  TO 'u_comptable'@'%';
SET DEFAULT ROLE 'role_connexion'  TO 'u_connexion'@'%';
SET DEFAULT ROLE 'role_admin'      TO 'u_admin'@'%';
SET DEFAULT ROLE 'role_commercial' TO 'u_commercial'@'%';
SET DEFAULT ROLE 'role_comptable'  TO 'u_comptable'@'%';

-- ---- Tests (se connecter avec le compte indique, puis SET @id_utilisateur = 2 ou 3 ;)
-- u_commercial : CALL emettre_devis(<un devis brouillon>);   -> ACCEPTE
-- u_commercial : CALL emettre_facture(<une facture brouillon>);  -> REFUSE (pas de droit EXECUTE)
-- u_commercial : INSERT INTO reglement ...;                  -> REFUSE (pas de droit INSERT)
-- u_comptable  : CALL emettre_facture(<une facture brouillon>);  -> ACCEPTE
-- u_comptable  : UPDATE reglement SET montant = 1 ...;       -> REFUSE
-- u_connexion  : SELECT * FROM client;                       -> REFUSE ; CALL chercher_utilisateur('admin.test'); -> ACCEPTE