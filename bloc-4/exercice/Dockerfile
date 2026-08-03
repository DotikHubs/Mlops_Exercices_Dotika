# La recette de l'image. Un livrable de la mission.
#
# Écris-la en deux temps, comme le cours :
#   TP 1 — une version simple qui construit et qui tourne.
#   TP 2 — la même, en construction à deux étages, et tu compares les tailles.
#
# La forme ci-dessous est celle du TP 2. Pour le TP 1, ignore le premier étage
# et installe les dépendances directement dans l'image finale.

# ─── étage atelier ────────────────────────────────────────────────────────────
# TODO : une base Python légère, version figée. Le cours en utilise une depuis
#        le bloc 3 — la même, en variante « slim ».
FROM ___ AS builder

WORKDIR /app

# TODO : les dépendances AVANT le code. Cet ordre décide de ce que Docker
#        garde en cache, et le TP 1 te fait mesurer la différence.
COPY ___ .

# --prefix installe tout dans un seul dossier, qu'on emportera tel quel.
RUN pip install --no-cache-dir --prefix=/install -r requirements.txt

# ─── image livrée ─────────────────────────────────────────────────────────────
# TODO : la même base que l'étage atelier, sans le « AS builder ».
FROM ___

WORKDIR /app

# TODO : récupère le résultat de l'atelier, et lui seul. Ni pip, ni compilateur,
#        ni cache ne doivent traverser. Destination : /usr/local
COPY --from=builder ___ ___

# TODO : le code de l'API et le modèle entraîné.
COPY ___ src/
COPY ___ models/

# TODO : critère 06 — le programme ne doit pas tourner en administrateur.
#        Crée un utilisateur, donne-lui le dossier où le service écrit
#        (/app/data), puis bascule dessus.
#        Trois instructions : RUN adduser…, et USER…
RUN adduser --disabled-password --gecos "" ___ \
    && mkdir -p /app/data \
    && chown -R ___ /app/data
USER ___

# EXPOSE ne publie rien : c'est une note pour qui lit l'image. Seul le -p d'un
# docker run, ou le ports: du compose, branche vraiment un port.
EXPOSE 8000

# TODO : la commande qui démarre le service. Forme JSON.
#        uvicorn doit écouter sur l'extérieur, pas seulement sur lui-même
#        (critère 02) — c'est l'option --host.
CMD [___]
