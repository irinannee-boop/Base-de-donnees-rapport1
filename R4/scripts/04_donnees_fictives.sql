
-- A executer une seule fois sur une base vide (les identifiants commencent a 1).
SET NAMES utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE projet_devis_test;
-- Utilisateur de l'audit (journal_audit) pendant le chargement : admin.test (id 1)
SET @id_utilisateur = 1;

INSERT INTO entreprise (
  code, activite, raison_social, sigle, forme_juridique, capital,
  logo, cachet, signature, nom_signataire, fonction_signataire,
  telephone, telephone_2, slogan, quartier, ville, boite_postale,
  niu, email, site_web, rccm, banque, mobile_money, rib, condition_general
) VALUES (
  1,
  'Vente de téléphones mobiles et accessoires',
  'Entreprise de Vente de Téléphones Mobiles du Mboa',
  'EVTMM',
  'SARL',
  1000000,
  'logo.png',
  'cachet.png',
  'signature.png',
  'Pauline Nkomo (fictif)',
  'Gérante',
  '+237 600 00 01 10',
  '+237 600 00 01 11',
  'EVTMM, proche de vous, proche de votre budget',
  'Mélen',
  'Yaoundé',
  'BP 4587',
  'M012600000001X (fictif)',
  'contact@evtmm.example',
  'https://evtmm.example',
  'CM-YAO-2026-B-00001 (fictif)',
  'Banque Exemple du Mfoundi',
  '+237 600 00 01 11 (fictif)',
  '10000 00000 00000000000 00 (fictif)',
  'Devis valable 30 jours. Acompte de 50 % à la commande, solde à la livraison. Paiement par virement, chèque, espèces ou Mobile Money. Pénalité de retard : 1,5 % par mois sur le solde échu. Garantie constructeur sur les appareils neufs ; 3 mois sur le reconditionné.'
);

-- Mots de passe de TEST (fictifs) : Admin#2026, Commercial#2026, Comptable#2026.
-- La base ne stocke que le hache PBKDF2 (format Werkzeug : check_password_hash).
INSERT INTO utilisateur (nom_utilisateur,role,mot_de_passe_hash) VALUES
  ('admin.test', 'administrateur', 'pbkdf2:sha256:600000$VtmCbbRwPQxd9lu0$830f37279b1ca3d3e00de56293074eefed222c2ec0b2c89af998fc07374a2190'),
  ('commercial.test', 'commercial', 'pbkdf2:sha256:600000$vlUHcAT3JjAWNUD2$f8976dde717d805830665952a6b828d32fea4c965f4b383c89d92b85c1f172ad'),
  ('comptable.test', 'comptable', 'pbkdf2:sha256:600000$9MDQvvQbSNDXdhab$30cb50f0aeb64c8f5e7217dd253a84fa4eaf24e47e29668ba9abe747c7488b5e');

INSERT INTO tva (taux,date_application) VALUES
  (19.25, '2026-01-01');

INSERT INTO famille (nom_famille) VALUES
  ('Smartphones'),
  ('Téléphones basiques'),
  ('Tablettes'),
  ('Chargeurs'),
  ('Écouteurs et audio'),
  ('Coques et protections'),
  ('Batteries externes'),
  ('Stockage');

INSERT INTO article (ref,nom,designation,description,prix_unitaire_ht,unite,idfamille) VALUES
  ('SMA-001', 'Smartphone M1', 'Smartphone Mboa modèle SMA-01', 'Article fictif, famille Smartphones', 45000, 'U', 1),
  ('SMA-002', 'Smartphone M2', 'Smartphone Mboa modèle SMA-02', 'Article fictif, famille Smartphones', 54000, 'U', 1),
  ('SMA-003', 'Smartphone M3', 'Smartphone Mboa modèle SMA-03', 'Article fictif, famille Smartphones', 63000, 'U', 1),
  ('SMA-004', 'Smartphone M4', 'Smartphone Mboa modèle SMA-04', 'Article fictif, famille Smartphones', 72000, 'U', 1),
  ('SMA-005', 'Smartphone M5', 'Smartphone Mboa modèle SMA-05', 'Article fictif, famille Smartphones', 81000, 'U', 1),
  ('SMA-006', 'Smartphone M6', 'Smartphone Mboa modèle SMA-06', 'Article fictif, famille Smartphones', 90000, 'U', 1),
  ('SMA-007', 'Smartphone M7', 'Smartphone Mboa modèle SMA-07', 'Article fictif, famille Smartphones', 99000, 'U', 1),
  ('SMA-008', 'Smartphone M8', 'Smartphone Mboa modèle SMA-08', 'Article fictif, famille Smartphones', 108000, 'U', 1),
  ('SMA-009', 'Smartphone M9', 'Smartphone Mboa modèle SMA-09', 'Article fictif, famille Smartphones', 117000, 'U', 1),
  ('SMA-010', 'Smartphone M10', 'Smartphone Mboa modèle SMA-10', 'Article fictif, famille Smartphones', 126000, 'U', 1),
  ('TEL-001', 'Téléphone à touches M1', 'Téléphone à touches Mboa modèle TEL-01', 'Article fictif, famille Téléphones basiques', 7000, 'U', 2),
  ('TEL-002', 'Téléphone à touches M2', 'Téléphone à touches Mboa modèle TEL-02', 'Article fictif, famille Téléphones basiques', 7900, 'U', 2),
  ('TEL-003', 'Téléphone à touches M3', 'Téléphone à touches Mboa modèle TEL-03', 'Article fictif, famille Téléphones basiques', 8800, 'U', 2),
  ('TEL-004', 'Téléphone à touches M4', 'Téléphone à touches Mboa modèle TEL-04', 'Article fictif, famille Téléphones basiques', 9700, 'U', 2),
  ('TEL-005', 'Téléphone à touches M5', 'Téléphone à touches Mboa modèle TEL-05', 'Article fictif, famille Téléphones basiques', 10600, 'U', 2),
  ('TEL-006', 'Téléphone à touches M6', 'Téléphone à touches Mboa modèle TEL-06', 'Article fictif, famille Téléphones basiques', 11500, 'U', 2),
  ('TEL-007', 'Téléphone à touches M7', 'Téléphone à touches Mboa modèle TEL-07', 'Article fictif, famille Téléphones basiques', 12400, 'U', 2),
  ('TEL-008', 'Téléphone à touches M8', 'Téléphone à touches Mboa modèle TEL-08', 'Article fictif, famille Téléphones basiques', 13300, 'U', 2),
  ('TEL-009', 'Téléphone à touches M9', 'Téléphone à touches Mboa modèle TEL-09', 'Article fictif, famille Téléphones basiques', 14200, 'U', 2),
  ('TEL-010', 'Téléphone à touches M10', 'Téléphone à touches Mboa modèle TEL-10', 'Article fictif, famille Téléphones basiques', 15100, 'U', 2),
  ('TAB-001', 'Tablette M1', 'Tablette Mboa modèle TAB-01', 'Article fictif, famille Tablettes', 60000, 'U', 3),
  ('TAB-002', 'Tablette M2', 'Tablette Mboa modèle TAB-02', 'Article fictif, famille Tablettes', 72000, 'U', 3),
  ('TAB-003', 'Tablette M3', 'Tablette Mboa modèle TAB-03', 'Article fictif, famille Tablettes', 84000, 'U', 3),
  ('TAB-004', 'Tablette M4', 'Tablette Mboa modèle TAB-04', 'Article fictif, famille Tablettes', 96000, 'U', 3),
  ('TAB-005', 'Tablette M5', 'Tablette Mboa modèle TAB-05', 'Article fictif, famille Tablettes', 108000, 'U', 3),
  ('TAB-006', 'Tablette M6', 'Tablette Mboa modèle TAB-06', 'Article fictif, famille Tablettes', 120000, 'U', 3),
  ('TAB-007', 'Tablette M7', 'Tablette Mboa modèle TAB-07', 'Article fictif, famille Tablettes', 132000, 'U', 3),
  ('TAB-008', 'Tablette M8', 'Tablette Mboa modèle TAB-08', 'Article fictif, famille Tablettes', 144000, 'U', 3),
  ('TAB-009', 'Tablette M9', 'Tablette Mboa modèle TAB-09', 'Article fictif, famille Tablettes', 156000, 'U', 3),
  ('TAB-010', 'Tablette M10', 'Tablette Mboa modèle TAB-10', 'Article fictif, famille Tablettes', 168000, 'U', 3),
  ('CHA-001', 'Chargeur M1', 'Chargeur Mboa modèle CHA-01', 'Article fictif, famille Chargeurs', 2500, 'U', 4),
  ('CHA-002', 'Chargeur M2', 'Chargeur Mboa modèle CHA-02', 'Article fictif, famille Chargeurs', 3000, 'U', 4),
  ('CHA-003', 'Chargeur M3', 'Chargeur Mboa modèle CHA-03', 'Article fictif, famille Chargeurs', 3500, 'U', 4),
  ('CHA-004', 'Chargeur M4', 'Chargeur Mboa modèle CHA-04', 'Article fictif, famille Chargeurs', 4000, 'U', 4),
  ('CHA-005', 'Chargeur M5', 'Chargeur Mboa modèle CHA-05', 'Article fictif, famille Chargeurs', 4500, 'U', 4),
  ('CHA-006', 'Chargeur M6', 'Chargeur Mboa modèle CHA-06', 'Article fictif, famille Chargeurs', 5000, 'U', 4),
  ('CHA-007', 'Chargeur M7', 'Chargeur Mboa modèle CHA-07', 'Article fictif, famille Chargeurs', 5500, 'U', 4),
  ('CHA-008', 'Chargeur M8', 'Chargeur Mboa modèle CHA-08', 'Article fictif, famille Chargeurs', 6000, 'U', 4),
  ('CHA-009', 'Chargeur M9', 'Chargeur Mboa modèle CHA-09', 'Article fictif, famille Chargeurs', 6500, 'U', 4),
  ('CHA-010', 'Chargeur M10', 'Chargeur Mboa modèle CHA-10', 'Article fictif, famille Chargeurs', 7000, 'U', 4),
  ('AUD-001', 'Casque audio M1', 'Casque audio Mboa modèle AUD-01', 'Article fictif, famille Écouteurs et audio', 3000, 'U', 5),
  ('AUD-002', 'Casque audio M2', 'Casque audio Mboa modèle AUD-02', 'Article fictif, famille Écouteurs et audio', 4200, 'U', 5),
  ('AUD-003', 'Casque audio M3', 'Casque audio Mboa modèle AUD-03', 'Article fictif, famille Écouteurs et audio', 5400, 'U', 5),
  ('AUD-004', 'Casque audio M4', 'Casque audio Mboa modèle AUD-04', 'Article fictif, famille Écouteurs et audio', 6600, 'U', 5),
  ('AUD-005', 'Casque audio M5', 'Casque audio Mboa modèle AUD-05', 'Article fictif, famille Écouteurs et audio', 7800, 'U', 5),
  ('AUD-006', 'Casque audio M6', 'Casque audio Mboa modèle AUD-06', 'Article fictif, famille Écouteurs et audio', 9000, 'U', 5),
  ('AUD-007', 'Casque audio M7', 'Casque audio Mboa modèle AUD-07', 'Article fictif, famille Écouteurs et audio', 10200, 'U', 5),
  ('AUD-008', 'Casque audio M8', 'Casque audio Mboa modèle AUD-08', 'Article fictif, famille Écouteurs et audio', 11400, 'U', 5),
  ('AUD-009', 'Casque audio M9', 'Casque audio Mboa modèle AUD-09', 'Article fictif, famille Écouteurs et audio', 12600, 'U', 5),
  ('AUD-010', 'Casque audio M10', 'Casque audio Mboa modèle AUD-10', 'Article fictif, famille Écouteurs et audio', 13800, 'U', 5),
  ('COQ-001', 'Coque de protection M1', 'Coque de protection Mboa modèle COQ-01', 'Article fictif, famille Coques et protections', 1500, 'U', 6),
  ('COQ-002', 'Coque de protection M2', 'Coque de protection Mboa modèle COQ-02', 'Article fictif, famille Coques et protections', 1850, 'U', 6),
  ('COQ-003', 'Coque de protection M3', 'Coque de protection Mboa modèle COQ-03', 'Article fictif, famille Coques et protections', 2200, 'U', 6),
  ('COQ-004', 'Coque de protection M4', 'Coque de protection Mboa modèle COQ-04', 'Article fictif, famille Coques et protections', 2550, 'U', 6),
  ('COQ-005', 'Coque de protection M5', 'Coque de protection Mboa modèle COQ-05', 'Article fictif, famille Coques et protections', 2900, 'U', 6),
  ('COQ-006', 'Coque de protection M6', 'Coque de protection Mboa modèle COQ-06', 'Article fictif, famille Coques et protections', 3250, 'U', 6),
  ('COQ-007', 'Coque de protection M7', 'Coque de protection Mboa modèle COQ-07', 'Article fictif, famille Coques et protections', 3600, 'U', 6),
  ('COQ-008', 'Coque de protection M8', 'Coque de protection Mboa modèle COQ-08', 'Article fictif, famille Coques et protections', 3950, 'U', 6),
  ('COQ-009', 'Coque de protection M9', 'Coque de protection Mboa modèle COQ-09', 'Article fictif, famille Coques et protections', 4300, 'U', 6),
  ('COQ-010', 'Coque de protection M10', 'Coque de protection Mboa modèle COQ-10', 'Article fictif, famille Coques et protections', 4650, 'U', 6),
  ('BAT-001', 'Batterie externe M1', 'Batterie externe Mboa modèle BAT-01', 'Article fictif, famille Batteries externes', 6000, 'U', 7),
  ('BAT-002', 'Batterie externe M2', 'Batterie externe Mboa modèle BAT-02', 'Article fictif, famille Batteries externes', 7500, 'U', 7),
  ('BAT-003', 'Batterie externe M3', 'Batterie externe Mboa modèle BAT-03', 'Article fictif, famille Batteries externes', 9000, 'U', 7),
  ('BAT-004', 'Batterie externe M4', 'Batterie externe Mboa modèle BAT-04', 'Article fictif, famille Batteries externes', 10500, 'U', 7),
  ('BAT-005', 'Batterie externe M5', 'Batterie externe Mboa modèle BAT-05', 'Article fictif, famille Batteries externes', 12000, 'U', 7),
  ('BAT-006', 'Batterie externe M6', 'Batterie externe Mboa modèle BAT-06', 'Article fictif, famille Batteries externes', 13500, 'U', 7),
  ('BAT-007', 'Batterie externe M7', 'Batterie externe Mboa modèle BAT-07', 'Article fictif, famille Batteries externes', 15000, 'U', 7),
  ('BAT-008', 'Batterie externe M8', 'Batterie externe Mboa modèle BAT-08', 'Article fictif, famille Batteries externes', 16500, 'U', 7),
  ('BAT-009', 'Batterie externe M9', 'Batterie externe Mboa modèle BAT-09', 'Article fictif, famille Batteries externes', 18000, 'U', 7),
  ('BAT-010', 'Batterie externe M10', 'Batterie externe Mboa modèle BAT-10', 'Article fictif, famille Batteries externes', 19500, 'U', 7),
  ('STO-001', 'Carte mémoire M1', 'Carte mémoire Mboa modèle STO-01', 'Article fictif, famille Stockage', 3500, 'U', 8),
  ('STO-002', 'Carte mémoire M2', 'Carte mémoire Mboa modèle STO-02', 'Article fictif, famille Stockage', 4600, 'U', 8),
  ('STO-003', 'Carte mémoire M3', 'Carte mémoire Mboa modèle STO-03', 'Article fictif, famille Stockage', 5700, 'U', 8),
  ('STO-004', 'Carte mémoire M4', 'Carte mémoire Mboa modèle STO-04', 'Article fictif, famille Stockage', 6800, 'U', 8),
  ('STO-005', 'Carte mémoire M5', 'Carte mémoire Mboa modèle STO-05', 'Article fictif, famille Stockage', 7900, 'U', 8),
  ('STO-006', 'Carte mémoire M6', 'Carte mémoire Mboa modèle STO-06', 'Article fictif, famille Stockage', 9000, 'U', 8),
  ('STO-007', 'Carte mémoire M7', 'Carte mémoire Mboa modèle STO-07', 'Article fictif, famille Stockage', 10100, 'U', 8),
  ('STO-008', 'Carte mémoire M8', 'Carte mémoire Mboa modèle STO-08', 'Article fictif, famille Stockage', 11200, 'U', 8),
  ('STO-009', 'Carte mémoire M9', 'Carte mémoire Mboa modèle STO-09', 'Article fictif, famille Stockage', 12300, 'U', 8),
  ('STO-010', 'Carte mémoire M10', 'Carte mémoire Mboa modèle STO-10', 'Article fictif, famille Stockage', 13400, 'U', 8);

INSERT INTO servises (references_,designation,prix_journalier) VALUES
  ('SRV-01', 'Configuration de téléphones', 15000),
  ('SRV-02', 'Réparation en atelier', 20000),
  ('SRV-03', 'Formation des utilisateurs', 30000),
  ('SRV-04', 'Installation sur site', 25000);

INSERT INTO client (nom,num_tel,type_client,niu) VALUES
  ('Client Fictif 01', '+237 600 10 00 01', 'physique', NULL),
  ('Client Fictif 02', '+237 600 10 00 02', 'physique', NULL),
  ('Société Fictif 03', '+237 600 10 00 03', 'morale', 'FICTIF-NIU-003'),
  ('Client Fictif 04', '+237 600 10 00 04', 'physique', NULL),
  ('Client Fictif 05', '+237 600 10 00 05', 'physique', NULL),
  ('Société Fictif 06', '+237 600 10 00 06', 'morale', 'FICTIF-NIU-006'),
  ('Client Fictif 07', '+237 600 10 00 07', 'physique', NULL),
  ('Client Fictif 08', '+237 600 10 00 08', 'physique', NULL),
  ('Société Fictif 09', '+237 600 10 00 09', 'morale', 'FICTIF-NIU-009'),
  ('Client Fictif 10', '+237 600 10 00 10', 'physique', NULL),
  ('Client Fictif 11', '+237 600 10 00 11', 'physique', NULL),
  ('Société Fictif 12', '+237 600 10 00 12', 'morale', 'FICTIF-NIU-012'),
  ('Client Fictif 13', '+237 600 10 00 13', 'physique', NULL),
  ('Client Fictif 14', '+237 600 10 00 14', 'physique', NULL),
  ('Société Fictif 15', '+237 600 10 00 15', 'morale', 'FICTIF-NIU-015'),
  ('Client Fictif 16', '+237 600 10 00 16', 'physique', NULL),
  ('Client Fictif 17', '+237 600 10 00 17', 'physique', NULL),
  ('Société Fictif 18', '+237 600 10 00 18', 'morale', 'FICTIF-NIU-018'),
  ('Client Fictif 19', '+237 600 10 00 19', 'physique', NULL),
  ('Client Fictif 20', '+237 600 10 00 20', 'physique', NULL),
  ('Société Fictif 21', '+237 600 10 00 21', 'morale', 'FICTIF-NIU-021'),
  ('Client Fictif 22', '+237 600 10 00 22', 'physique', NULL),
  ('Client Fictif 23', '+237 600 10 00 23', 'physique', NULL),
  ('Société Fictif 24', '+237 600 10 00 24', 'morale', 'FICTIF-NIU-024'),
  ('Client Fictif 25', '+237 600 10 00 25', 'physique', NULL);

INSERT INTO adresse_client (quartier,ville,adresse_complet,type_adresse,code) VALUES
  ('Quartier 01', 'Douala', 'Adresse fictive 1, Douala', 'facturation', 1),
  ('Quartier 02', 'Bafoussam', 'Adresse fictive 2, Bafoussam', 'facturation', 2),
  ('Quartier 03', 'Garoua', 'Adresse fictive 3, Garoua', 'facturation', 3),
  ('Quartier 04', 'Bamenda', 'Adresse fictive 4, Bamenda', 'facturation', 4),
  ('Quartier 05', 'Yaoundé', 'Adresse fictive 5, Yaoundé', 'facturation', 5),
  ('Quartier 06', 'Douala', 'Adresse fictive 6, Douala', 'facturation', 6),
  ('Quartier 07', 'Bafoussam', 'Adresse fictive 7, Bafoussam', 'facturation', 7),
  ('Quartier 08', 'Garoua', 'Adresse fictive 8, Garoua', 'facturation', 8),
  ('Quartier 09', 'Bamenda', 'Adresse fictive 9, Bamenda', 'facturation', 9),
  ('Quartier 10', 'Yaoundé', 'Adresse fictive 10, Yaoundé', 'facturation', 10),
  ('Quartier 11', 'Douala', 'Adresse fictive 11, Douala', 'facturation', 11),
  ('Quartier 12', 'Bafoussam', 'Adresse fictive 12, Bafoussam', 'facturation', 12),
  ('Quartier 13', 'Garoua', 'Adresse fictive 13, Garoua', 'facturation', 13),
  ('Quartier 14', 'Bamenda', 'Adresse fictive 14, Bamenda', 'facturation', 14),
  ('Quartier 15', 'Yaoundé', 'Adresse fictive 15, Yaoundé', 'facturation', 15),
  ('Quartier 16', 'Douala', 'Adresse fictive 16, Douala', 'facturation', 16),
  ('Quartier 17', 'Bafoussam', 'Adresse fictive 17, Bafoussam', 'facturation', 17),
  ('Quartier 18', 'Garoua', 'Adresse fictive 18, Garoua', 'facturation', 18),
  ('Quartier 19', 'Bamenda', 'Adresse fictive 19, Bamenda', 'facturation', 19),
  ('Quartier 20', 'Yaoundé', 'Adresse fictive 20, Yaoundé', 'facturation', 20),
  ('Quartier 21', 'Douala', 'Adresse fictive 21, Douala', 'facturation', 21),
  ('Quartier 22', 'Bafoussam', 'Adresse fictive 22, Bafoussam', 'facturation', 22),
  ('Quartier 23', 'Garoua', 'Adresse fictive 23, Garoua', 'facturation', 23),
  ('Quartier 24', 'Bamenda', 'Adresse fictive 24, Bamenda', 'facturation', 24),
  ('Quartier 25', 'Yaoundé', 'Adresse fictive 25, Yaoundé', 'facturation', 25);

-- DEVIS (iddoc 1)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('DEVIS', '2026-03-02', 'brouillon', 0, 0, FALSE, NULL, 1, 1, 1);

INSERT INTO devis (iddoc,date_validite) VALUES
  (1, '2026-04-01');

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 1);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (2, 108000, 1, 'SMA-008'),
  (3, 60000, 1, 'TAB-001'),
  (4, 4000, 1, 'CHA-004');

CALL emettre_document(1);

-- DEVIS (iddoc 2)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('DEVIS', '2026-03-03', 'brouillon', 0, 0, FALSE, NULL, 2, 1, 2);

INSERT INTO devis (iddoc,date_validite) VALUES
  (2, '2026-04-02');

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 2);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (3, 10600, 2, 'TEL-005'),
  (4, 144000, 2, 'TAB-008'),
  (1, 3000, 2, 'AUD-001');

CALL emettre_document(2);

-- DEVIS (iddoc 3)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('DEVIS', '2026-03-04', 'brouillon', 0, 0, FALSE, NULL, 3, 1, 3);

INSERT INTO devis (iddoc,date_validite) VALUES
  (3, '2026-04-03');

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 3);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (4, 72000, 3, 'TAB-002'),
  (1, 4500, 3, 'CHA-005'),
  (2, 11400, 3, 'AUD-008');

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (2, 'Main d''oeuvre', 3);

INSERT INTO ligne_main_doeuvre (nombre_de_main_doeuvre,nombre_de_jour,prix_journalier,id_section,id_servise) VALUES
  (2, 1.0, 25000, 4, 4);

CALL emettre_document(3);

-- DEVIS (iddoc 4)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('DEVIS', '2026-03-05', 'brouillon', 0, 0, FALSE, NULL, 4, 1, 4);

INSERT INTO devis (iddoc,date_validite) VALUES
  (4, '2026-04-04');

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 4);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (1, 156000, 5, 'TAB-009'),
  (2, 4200, 5, 'AUD-002'),
  (3, 2900, 5, 'COQ-005');

CALL emettre_document(4);

-- DEVIS (iddoc 5)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('DEVIS', '2026-03-06', 'brouillon', 5, 0, FALSE, NULL, 5, 1, 5);

INSERT INTO devis (iddoc,date_validite) VALUES
  (5, '2026-04-05');

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 5);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (2, 5000, 6, 'CHA-006'),
  (3, 12600, 6, 'AUD-009'),
  (4, 7500, 6, 'BAT-002');

CALL emettre_document(5);

-- DEVIS (iddoc 6)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('DEVIS', '2026-03-07', 'brouillon', 0, 0, FALSE, NULL, 6, 1, 6);

INSERT INTO devis (iddoc,date_validite) VALUES
  (6, '2026-04-06');

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 6);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (3, 5400, 7, 'AUD-003'),
  (4, 3250, 7, 'COQ-006'),
  (1, 18000, 7, 'BAT-009');

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (2, 'Main d''oeuvre', 6);

INSERT INTO ligne_main_doeuvre (nombre_de_main_doeuvre,nombre_de_jour,prix_journalier,id_section,id_servise) VALUES
  (1, 1.0, 30000, 8, 3);

CALL emettre_document(6);

-- DEVIS (iddoc 7)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('DEVIS', '2026-03-08', 'brouillon', 0, 2000, FALSE, NULL, 7, 1, 7);

INSERT INTO devis (iddoc,date_validite) VALUES
  (7, '2026-04-07');

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 7);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (4, 13800, 9, 'AUD-010'),
  (1, 9000, 9, 'BAT-003'),
  (2, 9000, 9, 'STO-006');

CALL emettre_document(7);

-- DEVIS (iddoc 8)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('DEVIS', '2026-03-09', 'brouillon', 0, 0, FALSE, NULL, 8, 1, 8);

INSERT INTO devis (iddoc,date_validite) VALUES
  (8, '2026-04-08');

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 8);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (1, 3600, 10, 'COQ-007'),
  (2, 19500, 10, 'BAT-010'),
  (3, 63000, 10, 'SMA-003');

CALL emettre_document(8);

-- DEVIS (iddoc 9)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('DEVIS', '2026-03-10', 'brouillon', 0, 0, FALSE, NULL, 9, 1, 9);

INSERT INTO devis (iddoc,date_validite) VALUES
  (9, '2026-04-09');

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 9);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (2, 10500, 11, 'BAT-004'),
  (3, 10100, 11, 'STO-007'),
  (4, 126000, 11, 'SMA-010');

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (2, 'Main d''oeuvre', 9);

INSERT INTO ligne_main_doeuvre (nombre_de_main_doeuvre,nombre_de_jour,prix_journalier,id_section,id_servise) VALUES
  (2, 1.0, 20000, 12, 2);

CALL emettre_document(9);

-- DEVIS (iddoc 10)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('DEVIS', '2026-03-11', 'brouillon', 5, 0, FALSE, NULL, 10, 1, 10);

INSERT INTO devis (iddoc,date_validite) VALUES
  (10, '2026-04-10');

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 10);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (3, 3500, 13, 'STO-001'),
  (4, 72000, 13, 'SMA-004'),
  (1, 12400, 13, 'TEL-007');

CALL emettre_document(10);

-- DEVIS (iddoc 11)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('DEVIS', '2026-03-12', 'brouillon', 0, 0, TRUE, 'Client exonere (cas fictif)', 11, 1, 11);

INSERT INTO devis (iddoc,date_validite) VALUES
  (11, '2026-04-11');

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 11);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (4, 11200, 14, 'STO-008'),
  (1, 7000, 14, 'TEL-001'),
  (2, 96000, 14, 'TAB-004');

CALL emettre_document(11);

-- DEVIS (iddoc 12)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('DEVIS', '2026-03-13', 'brouillon', 0, 0, FALSE, NULL, 12, 1, 12);

INSERT INTO devis (iddoc,date_validite) VALUES
  (12, '2026-04-12');

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 12);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (1, 81000, 15, 'SMA-005'),
  (2, 13300, 15, 'TEL-008'),
  (3, 2500, 15, 'CHA-001');

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (2, 'Main d''oeuvre', 12);

INSERT INTO ligne_main_doeuvre (nombre_de_main_doeuvre,nombre_de_jour,prix_journalier,id_section,id_servise) VALUES
  (1, 1.0, 15000, 16, 1);

CALL emettre_document(12);

-- DEVIS (iddoc 13)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('DEVIS', '2026-03-14', 'brouillon', 0, 0, FALSE, NULL, 13, 1, 13);

INSERT INTO devis (iddoc,date_validite) VALUES
  (13, '2026-04-13');

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 13);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (2, 7900, 17, 'TEL-002'),
  (3, 108000, 17, 'TAB-005'),
  (4, 6000, 17, 'CHA-008');

CALL emettre_document(13);

-- DEVIS (iddoc 14)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('DEVIS', '2026-03-15', 'brouillon', 0, 2000, FALSE, NULL, 14, 1, 14);

INSERT INTO devis (iddoc,date_validite) VALUES
  (14, '2026-04-14');

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 14);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (3, 14200, 18, 'TEL-009'),
  (4, 3000, 18, 'CHA-002'),
  (1, 7800, 18, 'AUD-005');

CALL emettre_document(14);

-- DEVIS (iddoc 15)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('DEVIS', '2026-03-16', 'brouillon', 5, 0, FALSE, NULL, 15, 1, 15);

INSERT INTO devis (iddoc,date_validite) VALUES
  (15, '2026-04-15');

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 15);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (4, 120000, 19, 'TAB-006'),
  (1, 6500, 19, 'CHA-009'),
  (2, 1850, 19, 'COQ-002');

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (2, 'Main d''oeuvre', 15);

INSERT INTO ligne_main_doeuvre (nombre_de_main_doeuvre,nombre_de_jour,prix_journalier,id_section,id_servise) VALUES
  (2, 1.0, 25000, 20, 4);

CALL emettre_document(15);

-- DEVIS (iddoc 16)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('DEVIS', '2026-03-17', 'brouillon', 0, 0, FALSE, NULL, 16, 1, 16);

INSERT INTO devis (iddoc,date_validite) VALUES
  (16, '2026-04-16');

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 16);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (1, 3500, 21, 'CHA-003'),
  (2, 9000, 21, 'AUD-006'),
  (3, 4300, 21, 'COQ-009');

CALL emettre_document(16);

-- DEVIS (iddoc 17)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('DEVIS', '2026-03-18', 'brouillon', 0, 0, FALSE, NULL, 17, 1, 17);

INSERT INTO devis (iddoc,date_validite) VALUES
  (17, '2026-04-17');

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 17);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (2, 7000, 22, 'CHA-010'),
  (3, 2200, 22, 'COQ-003'),
  (4, 13500, 22, 'BAT-006');

CALL emettre_document(17);

-- DEVIS (iddoc 18)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('DEVIS', '2026-03-19', 'brouillon', 0, 0, FALSE, NULL, 18, 1, 18);

INSERT INTO devis (iddoc,date_validite) VALUES
  (18, '2026-04-18');

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 18);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (3, 10200, 23, 'AUD-007'),
  (4, 4650, 23, 'COQ-010'),
  (1, 5700, 23, 'STO-003');

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (2, 'Main d''oeuvre', 18);

INSERT INTO ligne_main_doeuvre (nombre_de_main_doeuvre,nombre_de_jour,prix_journalier,id_section,id_servise) VALUES
  (1, 1.0, 30000, 24, 3);

CALL emettre_document(18);

-- DEVIS (iddoc 19)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('DEVIS', '2026-03-20', 'brouillon', 0, 0, FALSE, NULL, 19, 1, 19);

INSERT INTO devis (iddoc,date_validite) VALUES
  (19, '2026-04-19');

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 19);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (4, 2550, 25, 'COQ-004'),
  (1, 15000, 25, 'BAT-007'),
  (2, 13400, 25, 'STO-010');

CALL emettre_document(19);

-- DEVIS (iddoc 20)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('DEVIS', '2026-03-21', 'brouillon', 5, 0, FALSE, NULL, 20, 1, 20);

INSERT INTO devis (iddoc,date_validite) VALUES
  (20, '2026-04-20');

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 20);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (1, 6000, 26, 'BAT-001'),
  (2, 6800, 26, 'STO-004'),
  (3, 99000, 26, 'SMA-007');

CALL emettre_document(20);

-- DEVIS (iddoc 21)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('DEVIS', '2026-03-22', 'brouillon', 0, 2000, FALSE, NULL, 21, 1, 21);

INSERT INTO devis (iddoc,date_validite) VALUES
  (21, '2026-04-21');

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 21);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (2, 16500, 27, 'BAT-008'),
  (3, 45000, 27, 'SMA-001'),
  (4, 9700, 27, 'TEL-004');

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (2, 'Main d''oeuvre', 21);

INSERT INTO ligne_main_doeuvre (nombre_de_main_doeuvre,nombre_de_jour,prix_journalier,id_section,id_servise) VALUES
  (2, 1.0, 20000, 28, 2);

CALL emettre_document(21);

-- DEVIS (iddoc 22)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('DEVIS', '2026-03-23', 'brouillon', 0, 0, TRUE, 'Client exonere (cas fictif)', 22, 1, 22);

INSERT INTO devis (iddoc,date_validite) VALUES
  (22, '2026-04-22');

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 22);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (3, 7900, 29, 'STO-005'),
  (4, 108000, 29, 'SMA-008'),
  (1, 60000, 29, 'TAB-001');

CALL emettre_document(22);

-- DEVIS (iddoc 23)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('DEVIS', '2026-03-24', 'brouillon', 0, 0, FALSE, NULL, 23, 1, 23);

INSERT INTO devis (iddoc,date_validite) VALUES
  (23, '2026-04-23');

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 23);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (4, 54000, 30, 'SMA-002'),
  (1, 10600, 30, 'TEL-005'),
  (2, 144000, 30, 'TAB-008');

CALL emettre_document(23);

-- DEVIS (iddoc 24)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('DEVIS', '2026-03-25', 'brouillon', 0, 0, FALSE, NULL, 24, 1, 24);

INSERT INTO devis (iddoc,date_validite) VALUES
  (24, '2026-04-24');

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 24);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (1, 117000, 31, 'SMA-009'),
  (2, 72000, 31, 'TAB-002'),
  (3, 4500, 31, 'CHA-005');

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (2, 'Main d''oeuvre', 24);

INSERT INTO ligne_main_doeuvre (nombre_de_main_doeuvre,nombre_de_jour,prix_journalier,id_section,id_servise) VALUES
  (1, 1.0, 15000, 32, 1);

CALL emettre_document(24);

-- DEVIS (iddoc 25)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('DEVIS', '2026-03-26', 'brouillon', 5, 0, FALSE, NULL, 25, 1, 25);

INSERT INTO devis (iddoc,date_validite) VALUES
  (25, '2026-04-25');

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 25);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (2, 11500, 33, 'TEL-006'),
  (3, 156000, 33, 'TAB-009'),
  (4, 4200, 33, 'AUD-002');

CALL emettre_document(25);

-- DEVIS (iddoc 26)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('DEVIS', '2026-03-27', 'brouillon', 0, 0, FALSE, NULL, 1, 1, 1);

INSERT INTO devis (iddoc,date_validite) VALUES
  (26, '2026-04-26');

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 26);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (3, 84000, 34, 'TAB-003'),
  (4, 5000, 34, 'CHA-006'),
  (1, 12600, 34, 'AUD-009');

CALL emettre_document(26);

-- DEVIS (iddoc 27)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('DEVIS', '2026-03-28', 'brouillon', 0, 0, FALSE, NULL, 2, 1, 2);

INSERT INTO devis (iddoc,date_validite) VALUES
  (27, '2026-04-27');

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 27);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (4, 168000, 35, 'TAB-010'),
  (1, 5400, 35, 'AUD-003'),
  (2, 3250, 35, 'COQ-006');

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (2, 'Main d''oeuvre', 27);

INSERT INTO ligne_main_doeuvre (nombre_de_main_doeuvre,nombre_de_jour,prix_journalier,id_section,id_servise) VALUES
  (2, 1.0, 25000, 36, 4);

CALL emettre_document(27);

-- DEVIS (iddoc 28)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('DEVIS', '2026-03-29', 'brouillon', 0, 2000, FALSE, NULL, 3, 1, 3);

INSERT INTO devis (iddoc,date_validite) VALUES
  (28, '2026-04-28');

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 28);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (1, 5500, 37, 'CHA-007'),
  (2, 13800, 37, 'AUD-010'),
  (3, 9000, 37, 'BAT-003');

CALL emettre_document(28);

-- DEVIS (iddoc 29)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('DEVIS', '2026-03-30', 'brouillon', 0, 0, FALSE, NULL, 4, 1, 4);

INSERT INTO devis (iddoc,date_validite) VALUES
  (29, '2026-04-29');

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 29);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (2, 6600, 38, 'AUD-004'),
  (3, 3600, 38, 'COQ-007'),
  (4, 19500, 38, 'BAT-010');

CALL emettre_document(29);

-- DEVIS (iddoc 30)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('DEVIS', '2026-03-31', 'brouillon', 5, 0, FALSE, NULL, 5, 1, 5);

INSERT INTO devis (iddoc,date_validite) VALUES
  (30, '2026-04-30');

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 30);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (3, 1500, 39, 'COQ-001'),
  (4, 10500, 39, 'BAT-004'),
  (1, 10100, 39, 'STO-007');

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (2, 'Main d''oeuvre', 30);

INSERT INTO ligne_main_doeuvre (nombre_de_main_doeuvre,nombre_de_jour,prix_journalier,id_section,id_servise) VALUES
  (1, 1.0, 30000, 40, 3);

CALL emettre_document(30);

-- Reponses des clients aux devis
UPDATE document SET statut='accepte' WHERE iddoc BETWEEN 1 AND 18;
UPDATE document SET statut='refuse' WHERE iddoc BETWEEN 19 AND 22;
UPDATE document SET statut='expire' WHERE iddoc BETWEEN 23 AND 25;

-- FACTURE (iddoc 31)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('FACTURE', '2026-05-02', 'brouillon', 0, 0, FALSE, NULL, 1, 1, 1);

INSERT INTO facture (iddoc,date_echeance,id_devis,id_facture_origine) VALUES
  (31, '2026-06-01', 1, NULL);

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 31);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (2, 108000, 41, 'SMA-008'),
  (3, 60000, 41, 'TAB-001'),
  (4, 4000, 41, 'CHA-004');

CALL emettre_document(31);

-- FACTURE (iddoc 32)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('FACTURE', '2026-05-03', 'brouillon', 0, 0, FALSE, NULL, 2, 1, 2);

INSERT INTO facture (iddoc,date_echeance,id_devis,id_facture_origine) VALUES
  (32, '2026-06-02', 2, NULL);

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 32);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (3, 10600, 42, 'TEL-005'),
  (4, 144000, 42, 'TAB-008'),
  (1, 3000, 42, 'AUD-001');

CALL emettre_document(32);

-- FACTURE (iddoc 33)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('FACTURE', '2026-05-04', 'brouillon', 0, 0, FALSE, NULL, 3, 1, 3);

INSERT INTO facture (iddoc,date_echeance,id_devis,id_facture_origine) VALUES
  (33, '2026-06-03', 3, NULL);

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 33);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (4, 72000, 43, 'TAB-002'),
  (1, 4500, 43, 'CHA-005'),
  (2, 11400, 43, 'AUD-008');

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (2, 'Main d''oeuvre', 33);

INSERT INTO ligne_main_doeuvre (nombre_de_main_doeuvre,nombre_de_jour,prix_journalier,id_section,id_servise) VALUES
  (2, 1.0, 25000, 44, 4);

CALL emettre_document(33);

-- FACTURE (iddoc 34)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('FACTURE', '2026-05-05', 'brouillon', 0, 0, FALSE, NULL, 4, 1, 4);

INSERT INTO facture (iddoc,date_echeance,id_devis,id_facture_origine) VALUES
  (34, '2026-06-04', 4, NULL);

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 34);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (1, 156000, 45, 'TAB-009'),
  (2, 4200, 45, 'AUD-002'),
  (3, 2900, 45, 'COQ-005');

CALL emettre_document(34);

-- FACTURE (iddoc 35)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('FACTURE', '2026-05-06', 'brouillon', 5, 0, FALSE, NULL, 5, 1, 5);

INSERT INTO facture (iddoc,date_echeance,id_devis,id_facture_origine) VALUES
  (35, '2026-06-05', 5, NULL);

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 35);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (2, 5000, 46, 'CHA-006'),
  (3, 12600, 46, 'AUD-009'),
  (4, 7500, 46, 'BAT-002');

CALL emettre_document(35);

-- FACTURE (iddoc 36)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('FACTURE', '2026-05-07', 'brouillon', 0, 0, FALSE, NULL, 6, 1, 6);

INSERT INTO facture (iddoc,date_echeance,id_devis,id_facture_origine) VALUES
  (36, '2026-06-06', 6, NULL);

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 36);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (3, 5400, 47, 'AUD-003'),
  (4, 3250, 47, 'COQ-006'),
  (1, 18000, 47, 'BAT-009');

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (2, 'Main d''oeuvre', 36);

INSERT INTO ligne_main_doeuvre (nombre_de_main_doeuvre,nombre_de_jour,prix_journalier,id_section,id_servise) VALUES
  (1, 1.0, 30000, 48, 3);

CALL emettre_document(36);

-- FACTURE (iddoc 37)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('FACTURE', '2026-05-08', 'brouillon', 0, 2000, FALSE, NULL, 7, 1, 7);

INSERT INTO facture (iddoc,date_echeance,id_devis,id_facture_origine) VALUES
  (37, '2026-06-07', 7, NULL);

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 37);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (4, 13800, 49, 'AUD-010'),
  (1, 9000, 49, 'BAT-003'),
  (2, 9000, 49, 'STO-006');

CALL emettre_document(37);

-- FACTURE (iddoc 38)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('FACTURE', '2026-05-09', 'brouillon', 0, 0, FALSE, NULL, 8, 1, 8);

INSERT INTO facture (iddoc,date_echeance,id_devis,id_facture_origine) VALUES
  (38, '2026-06-08', 8, NULL);

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 38);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (1, 3600, 50, 'COQ-007'),
  (2, 19500, 50, 'BAT-010'),
  (3, 63000, 50, 'SMA-003');

CALL emettre_document(38);

-- FACTURE (iddoc 39)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('FACTURE', '2026-05-10', 'brouillon', 0, 0, FALSE, NULL, 9, 1, 9);

INSERT INTO facture (iddoc,date_echeance,id_devis,id_facture_origine) VALUES
  (39, '2026-06-09', 9, NULL);

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 39);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (2, 10500, 51, 'BAT-004'),
  (3, 10100, 51, 'STO-007'),
  (4, 126000, 51, 'SMA-010');

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (2, 'Main d''oeuvre', 39);

INSERT INTO ligne_main_doeuvre (nombre_de_main_doeuvre,nombre_de_jour,prix_journalier,id_section,id_servise) VALUES
  (2, 1.0, 20000, 52, 2);

CALL emettre_document(39);

-- FACTURE (iddoc 40)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('FACTURE', '2026-05-11', 'brouillon', 5, 0, FALSE, NULL, 10, 1, 10);

INSERT INTO facture (iddoc,date_echeance,id_devis,id_facture_origine) VALUES
  (40, '2026-06-10', 10, NULL);

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 40);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (3, 3500, 53, 'STO-001'),
  (4, 72000, 53, 'SMA-004'),
  (1, 12400, 53, 'TEL-007');

CALL emettre_document(40);

-- FACTURE (iddoc 41)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('FACTURE', '2026-05-12', 'brouillon', 0, 0, TRUE, 'Client exonere (cas fictif)', 11, 1, 11);

INSERT INTO facture (iddoc,date_echeance,id_devis,id_facture_origine) VALUES
  (41, '2026-06-11', 11, NULL);

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 41);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (4, 11200, 54, 'STO-008'),
  (1, 7000, 54, 'TEL-001'),
  (2, 96000, 54, 'TAB-004');

CALL emettre_document(41);

-- FACTURE (iddoc 42)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('FACTURE', '2026-05-13', 'brouillon', 0, 0, FALSE, NULL, 12, 1, 12);

INSERT INTO facture (iddoc,date_echeance,id_devis,id_facture_origine) VALUES
  (42, '2026-06-12', 12, NULL);

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 42);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (1, 81000, 55, 'SMA-005'),
  (2, 13300, 55, 'TEL-008'),
  (3, 2500, 55, 'CHA-001');

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (2, 'Main d''oeuvre', 42);

INSERT INTO ligne_main_doeuvre (nombre_de_main_doeuvre,nombre_de_jour,prix_journalier,id_section,id_servise) VALUES
  (1, 1.0, 15000, 56, 1);

CALL emettre_document(42);

-- FACTURE (iddoc 43)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('FACTURE', '2026-05-14', 'brouillon', 0, 0, FALSE, NULL, 13, 1, 13);

INSERT INTO facture (iddoc,date_echeance,id_devis,id_facture_origine) VALUES
  (43, '2026-06-13', 13, NULL);

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 43);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (2, 7900, 57, 'TEL-002'),
  (3, 108000, 57, 'TAB-005'),
  (4, 6000, 57, 'CHA-008');

CALL emettre_document(43);

-- FACTURE (iddoc 44)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('FACTURE', '2026-05-15', 'brouillon', 0, 2000, FALSE, NULL, 14, 1, 14);

INSERT INTO facture (iddoc,date_echeance,id_devis,id_facture_origine) VALUES
  (44, '2026-06-14', 14, NULL);

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 44);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (3, 14200, 58, 'TEL-009'),
  (4, 3000, 58, 'CHA-002'),
  (1, 7800, 58, 'AUD-005');

CALL emettre_document(44);

-- FACTURE (iddoc 45)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('FACTURE', '2026-05-16', 'brouillon', 5, 0, FALSE, NULL, 15, 1, 15);

INSERT INTO facture (iddoc,date_echeance,id_devis,id_facture_origine) VALUES
  (45, '2026-06-15', 15, NULL);

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 45);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (4, 120000, 59, 'TAB-006'),
  (1, 6500, 59, 'CHA-009'),
  (2, 1850, 59, 'COQ-002');

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (2, 'Main d''oeuvre', 45);

INSERT INTO ligne_main_doeuvre (nombre_de_main_doeuvre,nombre_de_jour,prix_journalier,id_section,id_servise) VALUES
  (2, 1.0, 25000, 60, 4);

CALL emettre_document(45);

-- FACTURE (iddoc 46)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('FACTURE', '2026-05-17', 'brouillon', 0, 0, FALSE, NULL, 16, 1, 16);

INSERT INTO facture (iddoc,date_echeance,id_devis,id_facture_origine) VALUES
  (46, '2026-06-16', 16, NULL);

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 46);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (1, 3500, 61, 'CHA-003'),
  (2, 9000, 61, 'AUD-006'),
  (3, 4300, 61, 'COQ-009');

CALL emettre_document(46);

-- FACTURE (iddoc 47)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('FACTURE', '2026-05-18', 'brouillon', 0, 0, FALSE, NULL, 17, 1, 17);

INSERT INTO facture (iddoc,date_echeance,id_devis,id_facture_origine) VALUES
  (47, '2026-06-17', 17, NULL);

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 47);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (2, 7000, 62, 'CHA-010'),
  (3, 2200, 62, 'COQ-003'),
  (4, 13500, 62, 'BAT-006');

CALL emettre_document(47);

-- FACTURE (iddoc 48)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('FACTURE', '2026-05-19', 'brouillon', 0, 0, FALSE, NULL, 18, 1, 18);

INSERT INTO facture (iddoc,date_echeance,id_devis,id_facture_origine) VALUES
  (48, '2026-06-18', 18, NULL);

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 48);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (3, 10200, 63, 'AUD-007'),
  (4, 4650, 63, 'COQ-010'),
  (1, 5700, 63, 'STO-003');

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (2, 'Main d''oeuvre', 48);

INSERT INTO ligne_main_doeuvre (nombre_de_main_doeuvre,nombre_de_jour,prix_journalier,id_section,id_servise) VALUES
  (1, 1.0, 30000, 64, 3);

CALL emettre_document(48);

-- AVOIR (iddoc 49)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('AVOIR', '2026-06-01', 'brouillon', 0, 0, FALSE, NULL, 17, 1, 17);

INSERT INTO facture (iddoc,date_echeance,id_devis,id_facture_origine,motif_avoir) VALUES
  (49, '2026-06-01', NULL, 47, 'Retour de marchandise (fictif)');

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 49);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (2, 7000, 65, 'CHA-010'),
  (3, 2200, 65, 'COQ-003'),
  (4, 13500, 65, 'BAT-006');

CALL emettre_document(49);

-- AVOIR (iddoc 50)
INSERT INTO document (type_doc,datecreation,statut,remise_pct,remise_montant,exonere,motif_exoneration,code,idvtva,id_ad_facturation) VALUES
  ('AVOIR', '2026-06-02', 'brouillon', 0, 0, FALSE, NULL, 18, 1, 18);

INSERT INTO facture (iddoc,date_echeance,id_devis,id_facture_origine,motif_avoir) VALUES
  (50, '2026-06-02', NULL, 48, 'Erreur de prix sur la facture (fictif)');

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (1, 'Fournitures', 50);

INSERT INTO ligne_document (quantite,prix_unitaire,id_section,ref) VALUES
  (3, 10200, 66, 'AUD-007'),
  (4, 4650, 66, 'COQ-010'),
  (1, 5700, 66, 'STO-003');

INSERT INTO section (num_section,nom_section,iddoc) VALUES
  (2, 'Main d''oeuvre', 50);

INSERT INTO ligne_main_doeuvre (nombre_de_main_doeuvre,nombre_de_jour,prix_journalier,id_section,id_servise) VALUES
  (1, 1.0, 30000, 67, 3);

CALL emettre_document(50);

UPDATE document SET statut='annulee_par_avoir' WHERE iddoc IN (47,48);

SELECT ROUND(ttc/2) INTO @m FROM v_reste_a_payer WHERE iddoc=31;
INSERT INTO reglement (date_reglement,montant,reference_reglement,mode_reglement,iddoc,id_utilisateur)
VALUES ('2026-06-11', @m, 'REG-FICTIF-001', 'virement', 31, 3);
SELECT reste_a_payer INTO @m FROM v_reste_a_payer WHERE iddoc=31;
INSERT INTO reglement (date_reglement,montant,reference_reglement,mode_reglement,iddoc,id_utilisateur)
VALUES ('2026-06-12', @m, 'REG-FICTIF-002', 'cheque', 31, 3);
SELECT ROUND(ttc/2) INTO @m FROM v_reste_a_payer WHERE iddoc=32;
INSERT INTO reglement (date_reglement,montant,reference_reglement,mode_reglement,iddoc,id_utilisateur)
VALUES ('2026-06-13', @m, 'REG-FICTIF-003', 'mobile_money', 32, 3);
SELECT reste_a_payer INTO @m FROM v_reste_a_payer WHERE iddoc=32;
INSERT INTO reglement (date_reglement,montant,reference_reglement,mode_reglement,iddoc,id_utilisateur)
VALUES ('2026-06-14', @m, 'REG-FICTIF-004', 'especes', 32, 3);
SELECT ROUND(ttc/2) INTO @m FROM v_reste_a_payer WHERE iddoc=33;
INSERT INTO reglement (date_reglement,montant,reference_reglement,mode_reglement,iddoc,id_utilisateur)
VALUES ('2026-06-15', @m, 'REG-FICTIF-005', 'virement', 33, 3);
SELECT reste_a_payer INTO @m FROM v_reste_a_payer WHERE iddoc=33;
INSERT INTO reglement (date_reglement,montant,reference_reglement,mode_reglement,iddoc,id_utilisateur)
VALUES ('2026-06-16', @m, 'REG-FICTIF-006', 'cheque', 33, 3);
SELECT ROUND(ttc/2) INTO @m FROM v_reste_a_payer WHERE iddoc=34;
INSERT INTO reglement (date_reglement,montant,reference_reglement,mode_reglement,iddoc,id_utilisateur)
VALUES ('2026-06-17', @m, 'REG-FICTIF-007', 'mobile_money', 34, 3);
SELECT reste_a_payer INTO @m FROM v_reste_a_payer WHERE iddoc=34;
INSERT INTO reglement (date_reglement,montant,reference_reglement,mode_reglement,iddoc,id_utilisateur)
VALUES ('2026-06-18', @m, 'REG-FICTIF-008', 'especes', 34, 3);
SELECT ROUND(ttc/2) INTO @m FROM v_reste_a_payer WHERE iddoc=35;
INSERT INTO reglement (date_reglement,montant,reference_reglement,mode_reglement,iddoc,id_utilisateur)
VALUES ('2026-06-19', @m, 'REG-FICTIF-009', 'virement', 35, 3);
SELECT reste_a_payer INTO @m FROM v_reste_a_payer WHERE iddoc=35;
INSERT INTO reglement (date_reglement,montant,reference_reglement,mode_reglement,iddoc,id_utilisateur)
VALUES ('2026-06-20', @m, 'REG-FICTIF-010', 'cheque', 35, 3);
SELECT ROUND(ttc/2) INTO @m FROM v_reste_a_payer WHERE iddoc=36;
INSERT INTO reglement (date_reglement,montant,reference_reglement,mode_reglement,iddoc,id_utilisateur)
VALUES ('2026-06-21', @m, 'REG-FICTIF-011', 'mobile_money', 36, 3);
SELECT reste_a_payer INTO @m FROM v_reste_a_payer WHERE iddoc=36;
INSERT INTO reglement (date_reglement,montant,reference_reglement,mode_reglement,iddoc,id_utilisateur)
VALUES ('2026-06-22', @m, 'REG-FICTIF-012', 'especes', 36, 3);
SELECT ROUND(ttc/2) INTO @m FROM v_reste_a_payer WHERE iddoc=37;
INSERT INTO reglement (date_reglement,montant,reference_reglement,mode_reglement,iddoc,id_utilisateur)
VALUES ('2026-06-23', @m, 'REG-FICTIF-013', 'virement', 37, 3);
SELECT reste_a_payer INTO @m FROM v_reste_a_payer WHERE iddoc=37;
INSERT INTO reglement (date_reglement,montant,reference_reglement,mode_reglement,iddoc,id_utilisateur)
VALUES ('2026-06-24', @m, 'REG-FICTIF-014', 'cheque', 37, 3);
SELECT ROUND(ttc/2) INTO @m FROM v_reste_a_payer WHERE iddoc=38;
INSERT INTO reglement (date_reglement,montant,reference_reglement,mode_reglement,iddoc,id_utilisateur)
VALUES ('2026-06-25', @m, 'REG-FICTIF-015', 'mobile_money', 38, 3);
SELECT reste_a_payer INTO @m FROM v_reste_a_payer WHERE iddoc=38;
INSERT INTO reglement (date_reglement,montant,reference_reglement,mode_reglement,iddoc,id_utilisateur)
VALUES ('2026-06-26', @m, 'REG-FICTIF-016', 'especes', 38, 3);
SELECT reste_a_payer INTO @m FROM v_reste_a_payer WHERE iddoc=39;
INSERT INTO reglement (date_reglement,montant,reference_reglement,mode_reglement,iddoc,id_utilisateur)
VALUES ('2026-06-27', @m, 'REG-FICTIF-017', 'virement', 39, 3);
SELECT reste_a_payer INTO @m FROM v_reste_a_payer WHERE iddoc=40;
INSERT INTO reglement (date_reglement,montant,reference_reglement,mode_reglement,iddoc,id_utilisateur)
VALUES ('2026-06-28', @m, 'REG-FICTIF-018', 'cheque', 40, 3);
SELECT reste_a_payer INTO @m FROM v_reste_a_payer WHERE iddoc=41;
INSERT INTO reglement (date_reglement,montant,reference_reglement,mode_reglement,iddoc,id_utilisateur)
VALUES ('2026-06-29', @m, 'REG-FICTIF-019', 'mobile_money', 41, 3);
SELECT reste_a_payer INTO @m FROM v_reste_a_payer WHERE iddoc=42;
INSERT INTO reglement (date_reglement,montant,reference_reglement,mode_reglement,iddoc,id_utilisateur)
VALUES ('2026-06-30', @m, 'REG-FICTIF-020', 'especes', 42, 3);
SELECT reste_a_payer INTO @m FROM v_reste_a_payer WHERE iddoc=43;
INSERT INTO reglement (date_reglement,montant,reference_reglement,mode_reglement,iddoc,id_utilisateur)
VALUES ('2026-07-01', @m, 'REG-FICTIF-021', 'virement', 43, 3);
SELECT ROUND(ttc/4) INTO @m FROM v_reste_a_payer WHERE iddoc=44;
INSERT INTO reglement (date_reglement,montant,reference_reglement,mode_reglement,iddoc,id_utilisateur)
VALUES ('2026-07-02', @m, 'REG-FICTIF-022', 'cheque', 44, 3);
SELECT ROUND(ttc/4) INTO @m FROM v_reste_a_payer WHERE iddoc=44;
INSERT INTO reglement (date_reglement,montant,reference_reglement,mode_reglement,iddoc,id_utilisateur)
VALUES ('2026-07-03', @m, 'REG-FICTIF-023', 'mobile_money', 44, 3);
SELECT ROUND(ttc/4) INTO @m FROM v_reste_a_payer WHERE iddoc=45;
INSERT INTO reglement (date_reglement,montant,reference_reglement,mode_reglement,iddoc,id_utilisateur)
VALUES ('2026-07-04', @m, 'REG-FICTIF-024', 'especes', 45, 3);
SELECT ROUND(ttc/4) INTO @m FROM v_reste_a_payer WHERE iddoc=45;
INSERT INTO reglement (date_reglement,montant,reference_reglement,mode_reglement,iddoc,id_utilisateur)
VALUES ('2026-07-05', @m, 'REG-FICTIF-025', 'virement', 45, 3);

-- Mise a jour des statuts de paiement
CREATE TEMPORARY TABLE tmp_reste AS SELECT iddoc, regle, reste_a_payer FROM v_reste_a_payer;
UPDATE document d JOIN tmp_reste v ON v.iddoc=d.iddoc
SET d.statut = IF(v.reste_a_payer=0,'payee','partiellement_payee') WHERE v.regle>0;
DROP TEMPORARY TABLE tmp_reste;

-- ============================================================================
-- Devis de référence CT-01 (cahier des charges §10, page 8 : TTC = 894 017 FCFA)
-- ============================================================================
INSERT INTO famille (nom_famille) VALUES ('Électricité bâtiment (CT-01)');
SET @fam_ct01 := LAST_INSERT_ID();

INSERT INTO article (ref, nom, designation, description, prix_unitaire_ht, unite, idfamille) VALUES
  ('CT01-DPN16', 'Disjoncteur DPN 16A',      'Disjoncteur DPN 16A',      'Article recette CT-01 (fictif)', 4500,  'U',  @fam_ct01),
  ('CT01-TH25',  'Câble TH 2,5 mm2',         'Câble TH 2,5 mm2',         'Article recette CT-01 (fictif)', 25000, 'RQ', @fam_ct01),
  ('CT01-INTVV', 'Interrupteur va-et-vient', 'Interrupteur va-et-vient', 'Article recette CT-01 (fictif)', 1500,  'U',  @fam_ct01),
  ('CT01-PC2PT', 'Prise de courant 2P+T',    'Prise de courant 2P+T',    'Article recette CT-01 (fictif)', 1500,  'U',  @fam_ct01),
  ('CT01-PIQ2M', 'Piquet de terre 2 m',      'Piquet de terre 2 m',      'Article recette CT-01 (fictif)', 20000, 'U',  @fam_ct01);

INSERT INTO servises (references_, designation, description, prix_journalier) VALUES
  ('CT01-MO-01', 'Saignées et passage des gaines',                   'Main-d''œuvre recette CT-01 (fictif)', 10000),
  ('CT01-MO-02', 'Pose des appareillages, câblage, mise en service', 'Main-d''œuvre recette CT-01 (fictif)', 12500);
SET @srv_ct01_1 := (SELECT id_servise FROM servises WHERE references_ = 'CT01-MO-01');
SET @srv_ct01_2 := (SELECT id_servise FROM servises WHERE references_ = 'CT01-MO-02');

INSERT INTO client (nom, num_tel, type_client, niu, archive)
VALUES ('Client Recette CT-01 (fictif)', '+237 600 00 09 99', 'morale', 'M092600000999Z (fictif)', FALSE);
SET @cli_ct01 := LAST_INSERT_ID();

INSERT INTO adresse_client (quartier, ville, adresse_complet, type_adresse, boite_postale, code)
VALUES ('Bastos', 'Yaoundé', 'Rue fictive CT-01, Yaoundé', 'facturation', 'BP 9999 Yaoundé', @cli_ct01);
SET @ad_ct01 := LAST_INSERT_ID();

INSERT INTO document (
  num, type_doc, datecreation, statut, remise_pct, remise_montant,
  exonere, code, idvtva, id_ad_facturation, id_ad_lieu_execution
) VALUES (
  NULL, 'DEVIS', '2026-12-16', 'brouillon', 2.00, 0,
  FALSE, @cli_ct01, (SELECT idvtva FROM tva WHERE date_application = '2026-01-01'),
  @ad_ct01, @ad_ct01
);
SET @doc_ct01 := LAST_INSERT_ID();

INSERT INTO devis (iddoc, date_validite)
VALUES (@doc_ct01, DATE_ADD('2026-12-16', INTERVAL 30 DAY));

INSERT INTO section (num_section, nom_section, iddoc)
VALUES (1, 'I – Fournitures', @doc_ct01);
SET @sec_ct01_1 := LAST_INSERT_ID();

INSERT INTO section (num_section, nom_section, iddoc)
VALUES (2, 'II – Main-d’œuvre', @doc_ct01);
SET @sec_ct01_2 := LAST_INSERT_ID();

INSERT INTO ligne_document (quantite, prix_unitaire, id_section, ref) VALUES
  (13, 4500,  @sec_ct01_1, 'CT01-DPN16'),
  (9,  25000, @sec_ct01_1, 'CT01-TH25'),
  (23, 1500,  @sec_ct01_1, 'CT01-INTVV'),
  (28, 1500,  @sec_ct01_1, 'CT01-PC2PT'),
  (4,  20000, @sec_ct01_1, 'CT01-PIQ2M');

INSERT INTO ligne_main_doeuvre (nombre_de_jour, nombre_de_main_doeuvre, prix_journalier, id_section, id_servise) VALUES
  (5, 3, 10000, @sec_ct01_2, @srv_ct01_1),
  (7, 2, 12500, @sec_ct01_2, @srv_ct01_2);

-- Vérification CT-01 : sous-totaux 440 000 et 325 000 ; TTC = 894 017 FCFA
SELECT num_section, nom_section, sous_total_ht
FROM v_sous_totaux_section
WHERE iddoc = @doc_ct01
ORDER BY num_section;

SELECT total_ht, remise, net_ht, tva, ttc
FROM v_totaux_document
WHERE iddoc = @doc_ct01;
