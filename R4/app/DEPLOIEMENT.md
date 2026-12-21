# Mettre l'application en ligne

À faire seulement si le groupe veut une adresse publique. En ligne, **uniquement des données fictives** (celles du script 04 le sont).
Exemple avec Railway (un service MySQL + un service web) ; le principe est le même chez Render, Aiven, etc.

## 1. Créer la base MySQL en ligne

1. Sur railway.com, créer un projet, puis **New → Database → MySQL**.
2. Dans l'onglet **Variables** du service MySQL, noter : `MYSQLHOST` (adresse publique : onglet *Connect*, « Public Network »), `MYSQLPORT`, `MYSQLUSER`, `MYSQLPASSWORD`.

## 2. Charger les scripts dans cette base

Depuis votre PC, dans le dossier `R4\script_corriges`, avec l'adresse et le port **publics** notés ci-dessus :

```powershell
$env:MYSQL_PWD = "MOT_DE_PASSE_RAILWAY"; foreach ($f in "01_script_r4.sql","02_script_R4.sql","03_script_R4.sql","04_script_R4.sql","05_audit.sql","06_controle_reglement.sql","07_protection_numero.sql") { mysql -h ADRESSE -P PORT -u root --default-character-set=utf8mb4 -e "source $f"; "$f terminé" }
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
| `DB_USER` | `${{MySQL.MYSQLUSER}}` |
| `DB_PASSWORD` | `${{MySQL.MYSQLPASSWORD}}` |
| `DB_NAME` | `projet_devis_test` |

(`PORT` est fourni automatiquement par Railway.)

5. *Settings → Networking → Generate Domain* : Railway donne l'adresse publique.

## 4. Vérifier

- Ouvrir `https://VOTRE-ADRESSE/sante` : doit afficher `"base": "ok"`.
- Ouvrir `https://VOTRE-ADRESSE/` et refaire le parcours du devis CT-01 (TTC 894 017).

Sans `SECRET_KEY`, `serveur.py` refuse volontairement de démarrer en ligne.
L'application n'a pas encore d'écran de connexion (prévu en R5 avec les rôles) : ne communiquez l'adresse qu'au groupe et à l'enseignant.
