# Application EVTMM : clients, catalogue, devis, factures, règlements

Application web Python (Flask) branchée sur la base MySQL `projet_devis_test`.
Architecture 3 tiers : navigateur → application Flask → MySQL. Toutes les requêtes sont paramétrées.
Les montants (HT, remise, TVA, TTC), le montant en lettres, la numérotation, la conversion devis → facture, les avoirs et le contrôle des règlements sont faits **par la base** (vues, procédures, déclencheurs) : l'application affiche et appelle.
L'application ne se connecte jamais avec `root` : un compte SQL par rôle (`u_connexion`, `u_admin`, `u_commercial`, `u_comptable`, script `07_roles_securite.sql`).

## Lancer l'application sur son PC (Windows)

Il faut : **MySQL Server 8** démarré et **Python 3.10 ou plus récent** (cocher « Add python.exe to PATH » à l'installation).

Ouvrir PowerShell dans le dossier `R4\app`, puis :

**Premier lancement** (crée la base à partir des scripts de `R4\scripts`) :

```powershell
powershell -ExecutionPolicy Bypass -File .\lancer.ps1 -ChargerBase
```

**Lancements suivants** (garde les données saisies) :

```powershell
powershell -ExecutionPolicy Bypass -File .\lancer.ps1
```

Le script demande le mot de passe MySQL, installe les modules Python, puis ouvre http://127.0.0.1:5000 dans le navigateur. Pour arrêter : Ctrl+C.

Options utiles : `-PortMySQL 3307` (si MySQL n'est pas sur 3306), `-Utilisateur monuser`, `-Port 8000` (port de l'application), `-Scripts <dossier>` (autres scripts SQL).

## Tester automatiquement

L'application doit être arrêtée ou non, peu importe. Dans `R4\app` :

```powershell
$env:DB_PASSWORD = "mot_de_passe_root_mysql"; python tests\test_parcours.py
```

91 vérifications : connexion et rôles (interface et base), pages, CRUD, refus de la base (CT-03, CT-04), devis CT-01 (894 017), calculs, émission et numérotation, 40 émissions simultanées (CT-06), archivage, journal d'audit, montant en lettres (CT-02), PDF (A4, polices embarquées, mentions, 50 lignes sur plusieurs pages, < 1 Mo, < 3 s), duplication, conversion en facture, règlements (refus d'un trop-payé), avoirs, expiration des devis, paramètres de l'entreprise.
Le mot de passe `root` sert seulement aux vérifications directes en base ; l'application, elle, utilise les comptes par rôle.
Le test **ajoute des données** : relancez ensuite `lancer.ps1 -ChargerBase` pour repartir d'une base propre.

## Connexion et rôles (EF-14, RG-19)

Comptes de démonstration créés par `04_donnees_fictives.sql` (**fictifs**, à changer avant toute vraie utilisation) :

| Identifiant | Mot de passe | Rôle | Peut |
|---|---|---|---|
| `admin.test` | `Admin#2026` | administrateur | tout, dont catalogue, paramètres de l'entreprise, journal |
| `commercial.test` | `Commercial#2026` | commercial | clients, devis (créer, émettre, dupliquer), PDF des devis |
| `comptable.test` | `Comptable#2026` | comptable | factures, avoirs, règlements, conversion d'un devis accepté |

Chaque refus est fait deux fois : par l'application (boutons masqués, message « réservé au rôle… ») et par la base (droits `GRANT` du compte SQL du rôle).

## Ce que fait l'application

| Page | Fonctions |
|---|---|
| Devis | liste, recherche, filtre par statut ; création en brouillon ; parties ; lignes d'articles et de main-d'œuvre ; remise en % ou en FCFA ; exonération de TVA ; **totaux recalculés pendant la saisie** (EF-05) ; montant TTC en lettres (EF-06) ; émission avec numéro `DEV-AAAA-NNNN` sans trou (EBD-05) ; accepté / refusé ; **expiration automatique** après la date de validité (EF-09) ; **duplication** en nouveau brouillon (EF-13) ; **PDF** (EF-08) ; suppression d'un brouillon |
| Factures | **conversion d'un devis accepté** en facture brouillon sans ressaisie (EF-10) ; échéance ; émission `FAC-AAAA-NNNN` ; **règlements** et reste à payer, trop-payé refusé par la base (EF-12) ; statuts émise / partiellement payée / payée ; **facture d'avoir** `AV-AAAA-NNNN` liée à la facture d'origine, avec motif (EF-11) ; PDF |
| Clients | liste, recherche (nom, téléphone, NIU), création avec adresse, modification, adresses de facturation et de chantier, **archivage** (jamais de suppression) |
| Articles | liste, recherche, filtre par famille, création, modification, suppression (refusée si l'article est utilisé) ; gestion des familles |
| Prestations | main-d'œuvre : liste, recherche, création, modification, suppression |
| Entreprise | (administrateur) raison sociale, adresse, NIU, RCCM, banque, signataire, conditions : repris dans chaque PDF |
| Journal | (administrateur) les 300 dernières opérations du journal d'audit (EF-17) |

Le PDF (A4, polices embarquées, en-tête et pied conformes ENF-01 à ENF-06, report des totaux sur plusieurs pages, cachet « SPÉCIMEN » et signature sur la dernière page, mention pédagogique ENSPY) est fabriqué par `pdf.py` avec reportlab ; un brouillon porte le filigrane BROUILLON.

À chaque connexion à la base, l'application envoie `SET @id_utilisateur` (l'utilisateur connecté) : le journal d'audit enregistre qui a fait quoi (RG-20).
L'adresse http://127.0.0.1:5000/sante indique si l'application et la base répondent.

## Fichiers

| Fichier | Rôle |
|---|---|
| `app.py` | l'application (connexion, rôles, routes, accès à la base) |
| `pdf.py` | fabrication du PDF d'un devis, d'une facture ou d'un avoir |
| `templates/`, `static/` | pages HTML, style, calcul des totaux en direct (`devis.js`), logo, cachet et signature (`static/identite/`, PNG transparents) |
| `serveur.py` | serveur de production (Waitress), utilisé par `lancer.ps1` et chez un hébergeur |
| `lancer.ps1` | lancement en une commande sous Windows |
| `tests/test_parcours.py` | test automatique complet |
| `requirements.txt`, `Procfile`, `exemple.env` | modules Python et réglages pour un hébergeur |
| `DEPLOIEMENT.md` | mise en ligne pas à pas |

## Problèmes fréquents

| Message | Solution |
|---|---|
| `Python est introuvable` | réinstaller Python en cochant « Add python.exe to PATH » |
| `Connexion MySQL refusee` | démarrer MySQL (Services Windows → MySQL80) ou corriger le mot de passe |
| `l'exécution de scripts est désactivée` | utiliser la commande avec `-ExecutionPolicy Bypass` ci-dessus |
| `Erreur dans 0X_….sql` | le message MySQL juste au-dessus indique la ligne fautive du script |
| Port 5000 déjà utilisé | ajouter `-Port 8000` |
