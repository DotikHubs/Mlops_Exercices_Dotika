"""Catalogue de livres — l'application fournie. Ne pas modifier.

Tout ce qui manque à cette application pour fonctionner est dans son
environnement d'exécution : c'est ce que la mission demande de construire.
"""
import os

import psycopg
from flask import Flask

app = Flask(__name__)

DB_HOST = os.environ.get("DB_HOST", "")
DB_NAME = os.environ.get("DB_NAME", "catalogue")
DB_USER = os.environ.get("DB_USER", "catalogue")
DB_PASSWORD = os.environ.get("DB_PASSWORD", "catalogue")

GABARIT = """<!doctype html>
<html lang="fr">
<head>
  <meta charset="utf-8">
  <title>Catalogue</title>
  <style>
    body {{ font-family: system-ui, sans-serif; max-width: 42rem;
           margin: 3rem auto; padding: 0 1rem; line-height: 1.6; color: #1a1a1a; }}
    table {{ border-collapse: collapse; width: 100%; }}
    th, td {{ text-align: left; padding: .4rem .6rem; border-bottom: 1px solid #e5e5e5; }}
    .panne {{ background: #fdecea; border-left: 4px solid #c0392b;
             padding: 1rem; border-radius: 3px; }}
    code {{ background: #f2f2f2; padding: .1rem .3rem; border-radius: 3px; }}
  </style>
</head>
<body data-etat="{etat}">
{corps}
</body>
</html>
"""

PANNE = """<h1>Catalogue</h1>
<div class="panne">
  <p><strong>Base de données injoignable.</strong></p>
  <p>L'application tourne — c'est déjà ça. Mais elle ne trouve personne au bout
     de <code>DB_HOST={hote}</code>.</p>
  <p>Message renvoyé par le pilote :</p>
  <pre>{erreur}</pre>
</div>
"""


def lire_livres():
    conninfo = (
        f"host={DB_HOST} dbname={DB_NAME} user={DB_USER} "
        f"password={DB_PASSWORD} connect_timeout=3"
    )
    with psycopg.connect(conninfo) as conn:
        with conn.cursor() as cur:
            cur.execute("select titre, auteur, annee from livres order by annee")
            return cur.fetchall()


@app.route("/")
def index():
    try:
        livres = lire_livres()
    except Exception as erreur:  # noqa: BLE001 — on veut afficher n'importe quel échec
        corps = PANNE.format(hote=DB_HOST or "(non défini)", erreur=erreur)
        return GABARIT.format(etat="db-injoignable", corps=corps), 200

    lignes = "\n".join(
        f"    <tr><td>{titre}</td><td>{auteur}</td><td>{annee}</td></tr>"
        for titre, auteur, annee in livres
    )
    corps = (
        f"<h1>Catalogue</h1>\n"
        f"<p>{len(livres)} ouvrages, lus dans PostgreSQL.</p>\n"
        f"<table>\n"
        f"  <thead><tr><th>Titre</th><th>Auteur</th><th>Année</th></tr></thead>\n"
        f"  <tbody>\n{lignes}\n  </tbody>\n"
        f"</table>"
    )
    return GABARIT.format(etat="ok", corps=corps), 200


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000)
