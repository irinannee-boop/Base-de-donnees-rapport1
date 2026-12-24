
-- ON DELETE CASCADE : l'élément enfant n'existe pas sans son parent (adresses d'un client ; devis, facture et sections d'un document ; lignes d'une section).
-- ON DELETE RESTRICT : on interdit de supprimer ce qui est déjà utilisé (famille, article, client, adresse, TVA, devis facturé, facture d'origine, facture réglée, prestation, utilisateur).
DROP DATABASE IF EXISTS projet_devis_test ;
CREATE DATABASE projet_devis_test
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_0900_ai_ci;
USE projet_devis_test; 
-- SET NAMES utf8mb4 : jeu de caractères utilisé par la connexion,

CREATE TABLE  entreprise (
    code             INT PRIMARY KEY CHECK (code = 1),
    activite         VARCHAR(70),
    raison_social    VARCHAR(100) NOT NULL,
    sigle            VARCHAR(50)  NOT NULL,
    forme_juridique  VARCHAR(70)  NOT NULL,
    capital          NUMERIC(14,0) NOT NULL CHECK (capital > 0),
    logo             VARCHAR(255) NOT NULL,
    cachet           VARCHAR(255) NOT NULL,
    signature        VARCHAR(255) NOT NULL,
    telephone        VARCHAR(70)  NOT NULL,
    slogan           VARCHAR(150),
    quartier         VARCHAR(70)   NOT NULL,
    ville            VARCHAR(70)  NOT NULL,
    boite_postale    VARCHAR(30)  NOT NULL,
    niu              VARCHAR(70)  NOT NULL,
    email            VARCHAR(70)  NOT NULL,
    rccm             VARCHAR(70)  NOT NULL,
    banque           VARCHAR(70)  NOT NULL,
    mobile_money     VARCHAR(70),
    rib              VARCHAR(70)  NOT NULL,
    condition_general TEXT        NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4; -- ENGINE=InnoDB : moteur de stockage qui gère les clés étrangères(FOREIGN KEY) et les transactions.
-- DEFAULT CHARSET=utf8mb4 : jeu de caractères de la table (accents).


CREATE TABLE famille (
    idfamille   INT AUTO_INCREMENT PRIMARY KEY,
    nom_famille VARCHAR(70) NOT NULL UNIQUE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE article (
    ref              VARCHAR(30) PRIMARY KEY,
    nom              VARCHAR(70) NOT NULL,
    designation      VARCHAR(150) NOT NULL UNIQUE,
    description      VARCHAR(255),
    prix_unitaire_ht NUMERIC(14,0) NOT NULL CHECK (prix_unitaire_ht > 0),
    unite            VARCHAR(5) NOT NULL
                     CHECK (unite IN ('U','ml','m2','RQ','FF','kg','h','j')),
    idfamille        INT NOT NULL,
    FOREIGN KEY (idfamille) REFERENCES famille(idfamille) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE tva (
    idvtva           INT AUTO_INCREMENT PRIMARY KEY,
    taux             NUMERIC(5,2) NOT NULL CHECK (taux >= 0 AND taux <= 100),
    date_application DATE NOT NULL UNIQUE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE client (
    code        INT AUTO_INCREMENT PRIMARY KEY,
    nom         VARCHAR(50) NOT NULL,
    num_tel     VARCHAR(70) NOT NULL,
    type_client VARCHAR(10) NOT NULL
                CHECK (type_client IN ('physique','morale')),
    niu         VARCHAR(70) UNIQUE,
    CONSTRAINT ck_client_niu_morale
        CHECK (type_client = 'physique' OR niu IS NOT NULL)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE adresse_client (
    id_ad           INT AUTO_INCREMENT PRIMARY KEY,
    quartier        VARCHAR(70),
    ville           VARCHAR(70) NOT NULL,
    adresse_complet VARCHAR(150) NOT NULL,
    type_adresse    VARCHAR(20) NOT NULL
                    CHECK (type_adresse IN ('facturation','chantier')),
    boite_postale   VARCHAR(30),
    code            INT NOT NULL,
    UNIQUE (id_ad, code),
    FOREIGN KEY (code) REFERENCES client(code) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE utilisateur (
    id_utilisateur  INT AUTO_INCREMENT PRIMARY KEY,
    nom_utilisateur VARCHAR(70) NOT NULL UNIQUE,
    role            VARCHAR(20) NOT NULL
                    CHECK (role IN ('administrateur','commercial','comptable')),
    mot_de_passe_hash VARCHAR(255) NOT NULL,   -- jamais le mot de passe en clair : hache par l'application
    actif           BOOLEAN NOT NULL DEFAULT TRUE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE compteur (
    idcompteur    INT AUTO_INCREMENT PRIMARY KEY,
    type_document VARCHAR(3) NOT NULL CHECK (type_document IN ('DEV','FAC','AV')),
    dernier_num   INT NOT NULL DEFAULT 0 CHECK (dernier_num >= 0),
    annee         INT NOT NULL CHECK (annee >= 2026),
    CONSTRAINT uq_compteur UNIQUE (type_document, annee)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE document (
    iddoc              INT AUTO_INCREMENT PRIMARY KEY,
    num                VARCHAR(20) UNIQUE,   -- NULL tant que brouillon
    type_doc           VARCHAR(10) NOT NULL
                       CHECK (type_doc IN ('DEVIS','FACTURE','AVOIR')),
    datecreation       DATE NOT NULL DEFAULT (CURRENT_DATE),
    statut             VARCHAR(25) NOT NULL,
    remise_pct         NUMERIC(5,2)  NOT NULL DEFAULT 0
                       CHECK (remise_pct >= 0 AND remise_pct <= 100),
    remise_montant     NUMERIC(14,0) NOT NULL DEFAULT 0
                       CHECK (remise_montant >= 0),
    exonere            BOOLEAN NOT NULL DEFAULT FALSE,
    motif_exoneration  VARCHAR(150),
    code               INT NOT NULL,
    idvtva             INT NOT NULL,
    id_ad_facturation  INT NOT NULL,
    id_ad_lieu_execution INT,
    date_emission      DATE NULL,           -- renseignee a l'emission
    id_utilisateur     INT NULL,            -- auteur du document (rempli par trigger)
    FOREIGN KEY (code) REFERENCES client(code) ON DELETE RESTRICT,
    FOREIGN KEY (idvtva) REFERENCES tva(idvtva) ON DELETE RESTRICT,
    FOREIGN KEY (id_ad_facturation, code) REFERENCES adresse_client(id_ad, code) ON DELETE RESTRICT,
    FOREIGN KEY (id_ad_lieu_execution, code) REFERENCES adresse_client(id_ad, code) ON DELETE RESTRICT,
    FOREIGN KEY (id_utilisateur) REFERENCES utilisateur(id_utilisateur) ON DELETE RESTRICT,
    CONSTRAINT ck_remise_unique
        CHECK (remise_pct = 0 OR remise_montant = 0),
    CONSTRAINT ck_exoneration_motif
        CHECK (exonere = FALSE OR motif_exoneration IS NOT NULL),
    CONSTRAINT ck_num_si_emis
        CHECK (statut = 'brouillon' OR num IS NOT NULL),
    CONSTRAINT ck_statut_selon_type CHECK (
        (type_doc = 'DEVIS' AND statut IN
            ('brouillon','envoye','accepte','refuse','expire'))
        OR
        (type_doc IN ('FACTURE','AVOIR') AND statut IN
            ('brouillon','emise','partiellement_payee','payee','annulee_par_avoir'))
    )
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE devis (
    iddoc         INT PRIMARY KEY,
    date_validite DATE NOT NULL,
    FOREIGN KEY (iddoc) REFERENCES document(iddoc) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE facture (
    iddoc              INT PRIMARY KEY,
    date_echeance      DATE NOT NULL,
    id_devis           INT,
    id_facture_origine INT,
    motif_avoir        VARCHAR(255) NULL,   -- obligatoire pour un avoir
    CONSTRAINT ck_motif_avoir CHECK (id_facture_origine IS NULL OR motif_avoir IS NOT NULL),
    FOREIGN KEY (iddoc) REFERENCES document(iddoc) ON DELETE CASCADE,
    FOREIGN KEY (id_devis) REFERENCES devis(iddoc) ON DELETE RESTRICT,
    FOREIGN KEY (id_facture_origine) REFERENCES facture(iddoc) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE section (
    id_section  INT AUTO_INCREMENT PRIMARY KEY,
    num_section INT NOT NULL CHECK (num_section > 0),
    nom_section VARCHAR(70) NOT NULL,
    iddoc       INT NOT NULL,
    CONSTRAINT uq_section_doc UNIQUE (iddoc, num_section),
    FOREIGN KEY (iddoc) REFERENCES document(iddoc) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE ligne_document (
    id_ligne_document INT AUTO_INCREMENT PRIMARY KEY,
    quantite          NUMERIC(12,2) NOT NULL CHECK (quantite > 0),
    prix_unitaire     NUMERIC(14,0) NOT NULL CHECK (prix_unitaire > 0),
    id_section        INT NOT NULL,
    ref               VARCHAR(30) NOT NULL,
    num_ligne         INT NULL CHECK (num_ligne > 0),   -- numero d'ordre dans la section (rempli par trigger)
    CONSTRAINT uq_ligne_ordre UNIQUE (id_section, num_ligne),
    FOREIGN KEY (id_section) REFERENCES section(id_section) ON DELETE CASCADE,
    FOREIGN KEY (ref) REFERENCES article(ref) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE servises (
    id_servise      INT AUTO_INCREMENT PRIMARY KEY,
    references_     VARCHAR(70)  NOT NULL UNIQUE,
    designation     VARCHAR(150) NOT NULL UNIQUE,
    description     VARCHAR(255),
    prix_journalier NUMERIC(14,0) NOT NULL CHECK (prix_journalier > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE ligne_main_doeuvre (
    id_main_doeuvre        INT AUTO_INCREMENT PRIMARY KEY,
    nombre_de_main_doeuvre INT NOT NULL CHECK (nombre_de_main_doeuvre > 0),
    nombre_de_jour         NUMERIC(12,2) NOT NULL CHECK (nombre_de_jour > 0),
    prix_journalier        NUMERIC(14,0) NOT NULL CHECK (prix_journalier > 0),
    id_section             INT NOT NULL,
    id_servise             INT NOT NULL,
    num_ligne              INT NULL CHECK (num_ligne > 0),   -- numero d'ordre dans la section (rempli par trigger)
    CONSTRAINT uq_mo_ordre UNIQUE (id_section, num_ligne),
    FOREIGN KEY (id_section) REFERENCES section(id_section) ON DELETE CASCADE,
    FOREIGN KEY (id_servise) REFERENCES servises(id_servise) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE reglement (
    id_reglement        INT AUTO_INCREMENT PRIMARY KEY,
    date_reglement      DATE NOT NULL DEFAULT (CURRENT_DATE),
    montant             NUMERIC(14,0) NOT NULL CHECK (montant > 0),
    reference_reglement VARCHAR(70),
    mode_reglement      VARCHAR(20) NOT NULL
                        CHECK (mode_reglement IN
                               ('especes','virement','cheque','mobile_money')),
    iddoc               INT NOT NULL,
    id_utilisateur      INT NOT NULL,
    FOREIGN KEY (iddoc) REFERENCES facture(iddoc) ON DELETE RESTRICT,
    FOREIGN KEY (id_utilisateur) REFERENCES utilisateur(id_utilisateur) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE journal_audit (
    id_journal_audit  INT AUTO_INCREMENT PRIMARY KEY,
    action            VARCHAR(70) NOT NULL,
    date_action       DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    nom_table         VARCHAR(70) NOT NULL,
    id_enregistrement INT,
    ancienne_valeur   TEXT,
    nouvelle_valeur   TEXT,
    id_utilisateur    INT NOT NULL,
    FOREIGN KEY (id_utilisateur) REFERENCES utilisateur(id_utilisateur) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
USE projet_devis_test;

ALTER TABLE client
    ADD COLUMN archive BOOLEAN NOT NULL DEFAULT FALSE;

ALTER TABLE entreprise
    ADD COLUMN site_web           VARCHAR(100) NULL AFTER email,
    ADD COLUMN telephone_2        VARCHAR(70)  NULL AFTER telephone,
    ADD COLUMN nom_signataire     VARCHAR(100) NOT NULL AFTER signature,
    ADD COLUMN fonction_signataire VARCHAR(100) NOT NULL AFTER nom_signataire;
