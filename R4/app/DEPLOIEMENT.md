# Mettre l'application en ligne

À faire seulement si le groupe veut une adresse publique. En ligne, **uniquement des données fictives** (celles du script 04 le sont).
Exemple avec Railway (un service MySQL + un service web) ; le principe est le même chez Render, Aiven, etc.

## 1. Créer la base MySQL en ligne

1. Sur railway.com, créer un projet, puis **New → Database → MySQL**.
2. Dans l'onglet **Variables** du service MySQL, noter : `MYSQLHOST` (adresse publique : onglet *Connect*, « Public Network »), `MYSQLPORT`, `MYSQLUSER`, `MYSQLPASSWORD`.

## 2. Charger les scripts dans cette base

Depuis votre PC, dans le dossier `R4\scripts`, avec l'adresse et le port **publics** notés ci-dessus :

```powershell
$env:MYSQL_PWD = "MOT_DE_PASSE_RAILWAY"; foreach ($f in "01_creation_tables.sql","02_contraintes_triggers.sql","03_totaux_emission.sql","04_donnees_fictives.sql","07_roles_securite.sql","09_fonctions_application.sql") { mysql -h ADRESSE -P PORT -u root --default-character-set=utf8mb4 -e "source $f"; "$f terminé" }
```

Si MySQL répond `ERROR 1419 … log_bin_trust_function_creators`, exécuter d'abord :

```powershell
mysql -h ADRESSE -P PORT -u root -e "SET GLOBAL log_bin_trust_function_creators = 1;"
```

puis relancer la boucle.

## 3. Créer le service web

1. Mettre le dossier `R4/app` sur GitHub (c'est vous qui poussez).
2. Sur Railway : **New → GitHub Repo**, choisir le dépôt, et dans *Settings → Root Directory* indiquer `R4/app`.
3. Railway détecte Python (`requirements.txt`) et lance `python serveur.py` (`Procfile`).
4. Dans l'onglet **Variables** du service web, ajouter :

| Variable | Valeur |
|---|---|
| `HOST` | `0.0.0.0` |
| `SECRET_KEY` | une longue phrase secrète (au moins 30 caractères) |
| `DB_HOST` | `${{MySQL.MYSQLHOST}}` |
| `DB_PORT` | `${{MySQL.MYSQLPORT}}` |
| `DB_NAME` | `projet_devis_test` |

(`PORT` est fourni automatiquement par Railway.)

L'application se connecte avec les comptes par rôle créés par `07_roles_securite.sql` (`u_connexion`, `u_admin`, `u_commercial`, `u_comptable`), pas avec `root`. Leurs mots de passe par défaut sont ceux, fictifs, du script 07. Pour les changer : `ALTER USER 'u_admin'@'%' IDENTIFIED BY '...';` dans MySQL, puis ajouter la variable correspondante au service web : `DB_PASSWORD_CONNEXION`, `DB_PASSWORD_ADMIN`, `DB_PASSWORD_COMMERCIAL`, `DB_PASSWORD_COMPTABLE`.

5. *Settings → Networking → Generate Domain* : Railway donne l'adresse publique.

## 4. Vérifier

- Ouvrir `https://VOTRE-ADRESSE/sante` : doit afficher `"base": "ok"`.
- Ouvrir `https://VOTRE-ADRESSE/`, se connecter avec `admin.test` (comptes fictifs : voir README), ouvrir le devis CT-01 (TTC 894 017) et cliquer « Télécharger le PDF ».

Sans `SECRET_KEY`, `serveur.py` refuse volontairement de démarrer en ligne.
## 5. Mettre à jour une base déjà en ligne

Après une modification des scripts, relancer la boucle de l'étape 2 : le script 01 supprime et recrée la base, les autres la remplissent. **Toutes les données saisies en ligne sont effacées** (ce ne sont que des données fictives). Ensuite, sur Railway, *Deployments → Redeploy* du service web.
