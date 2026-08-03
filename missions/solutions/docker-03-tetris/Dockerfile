FROM debian:bookworm-slim

RUN apt-get update && apt-get install -y --no-install-recommends vitetris \
    && rm -rf /var/lib/apt/lists/*

# Debian range les jeux dans /usr/games, que le PATH d'un conteneur minimal
# ne contient pas. On l'ajoute DEVANT l'existant, sans le réécrire.
ENV PATH="/usr/games:${PATH}"

# Sans cette ligne, vitetris suppose le terminal le plus pauvre et s'affiche
# en noir et blanc.
ENV TERM=xterm-256color

# Forme JSON : le jeu devient le processus n° 1, sans shell entre lui et toi.
CMD ["vitetris"]
