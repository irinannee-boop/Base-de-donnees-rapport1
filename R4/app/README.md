# Application EVTMM : clients, articles, devis (R4)

Application web Python (Flask) branchée sur la base MySQL `projet_devis_test`.
Architecture 3 tiers : navigateur → application Flask → MySQL. Toutes les requêtes sont paramétrées.
Les montants (HT, remise, TVA, TTC) et la numérotation sont calculés **par la base** (vues et procédure stockée) : l'application affiche et appelle.

## Lancer l'application sur son PC (Windows)

Il faut : **MySQL Server 8** démarré et **Python 3.10 ou plus récent** (cocher « Add python.exe to PATH » à l'installation).

Ouvrir PowerShell dans le dossier `R4\app`, puis :

**Premier lancement** (crée la base à partir des 7 scripts de `R4\script_corriges`) :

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
$env:DB_PASSWORD = "votre_mot_de_passe"; python tests\test_parcours.py
```

Environ 50 vérifications : pages, CRUD, refus de la base (CT-03, CT-04), devis CT-01 (894 017), calculs, émission et numérotation, 40 émissions simultanées (CT-06), archivage, journal d'audit.
Le test **ajoute des données** : relancez ensuite `lancer.ps1 -ChargerBase` pour repartir d'une base propre.

## Ce que fait l'application

| Page | Fonctions |
|---|---|
| Devis | liste, recherche, filtre par statut ; création en brouillon ; parties ; lignes d'articles et de main-d'œuvre ; remise en % ou en FCFA ; exonération de TVA ; **totaux recalculés pendant la saisie** (EF-05) ; émission avec numéro `DEV-AAAA-NNNN` sans trou (EBD-05) ; accepté / refusé / expiré ; suppression d'un brouillon |
| Clients | liste, recherche (nom, téléphone, NIU), création avec adresse, modification, adresses de facturation et de chantier, **archivage** (jamais de suppression) |
| Articles | liste, recherche, filtre par famille, création, modification, suppression (refusée si l'article est utilisé) ; gestion des familles |
| Prestations | main-d'œuvre : liste, recherche, création, modification, suppression |

Le menu « Utilisateur » (en haut à droite) indique qui travaille : l'application envoie `SET @id_utilisateur` à chaque connexion, et le journal d'audit enregistre qui a fait quoi (RG-20).
L'adresse http://127.0.0.1:5000/sante indique si l'application et la base répondent.

## Fichiers

| Fichier | Rôle |
|---|---|
| `app.py` | l'application (routes, accès à la base) |
| `templates/`, `static/` | pages HTML, style, calcul des totaux en direct (`devis.js`) |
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
