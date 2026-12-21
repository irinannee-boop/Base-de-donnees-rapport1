"""Serveur de production (Waitress) : marche sous Windows comme sous Linux, en local comme chez un hebergeur.

    python serveur.py

Variables utiles : HOST (127.0.0.1 en local, 0.0.0.0 chez un hebergeur), PORT (5000), SECRET_KEY,
DB_HOST, DB_PORT, DB_USER, DB_PASSWORD, DB_NAME (ou MYSQLHOST, MYSQLPORT, MYSQLUSER, MYSQLPASSWORD).
"""
import os
import sys

import pymysql
from waitress import serve

from app import CONFIG, app

hote = os.environ.get("HOST", "127.0.0.1")
port = int(os.environ.get("PORT", "5000"))

if hote != "127.0.0.1" and app.secret_key == "evtmm-dev-seulement":
    sys.exit("ARRET : definissez SECRET_KEY (une longue phrase secrete) avant de mettre l'application en ligne.")

try:
    pymysql.connect(**CONFIG).close()
    print(f"Base {CONFIG['database']} joignable sur {CONFIG['host']}:{CONFIG['port']}.")
except pymysql.MySQLError as e:
    print(f"ATTENTION : base injoignable ({e}). Verifiez MySQL et le mot de passe (DB_PASSWORD).")

print(f"Application disponible sur http://{'127.0.0.1' if hote == '0.0.0.0' else hote}:{port}  (Ctrl+C pour arreter)")
serve(app, host=hote, port=port, threads=8)
