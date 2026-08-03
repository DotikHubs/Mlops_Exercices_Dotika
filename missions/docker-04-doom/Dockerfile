# Complète les trois lignes marquées TODO, puis construis l'image :
#   docker build -t doom:1.0 .
#
# Prends le temps de lire start.sh avant : ce Dockerfile ne fait qu'installer
# ce dont ce script a besoin.

# TODO : la même base minimale qu'en mission 03.
FROM ___

# TODO : remplace ___ par les six paquets, séparés par des espaces.
#
#   chocolate-doom  le moteur de jeu (le WAD, lui, viendra d'un volume)
#   xvfb            le serveur graphique sans écran
#   x11vnc          la diffusion de cet écran en VNC
#   novnc           le client VNC en HTML, servi au navigateur
#   websockify      le pont entre VNC et WebSocket
#   procps          ps et consorts, pour aller voir ce qui tourne dedans
#
# Le reste de la ligne t'est donné. Le ln -sf fait de vnc.html la page
# d'accueil : sans lui, la racine du site afficherait une liste de fichiers.
RUN apt-get update && apt-get install -y --no-install-recommends \
      ___ \
    && ln -sf /usr/share/novnc/vnc.html /usr/share/novnc/index.html \
    && rm -rf /var/lib/apt/lists/*

# TODO : Debian range chocolate-doom là où il range vitetris, et le PATH d'un
#        conteneur minimal ne l'y cherche toujours pas. Tu as déjà écrit cette
#        ligne en mission 03.
___

COPY start.sh /usr/local/bin/start.sh
RUN chmod +x /usr/local/bin/start.sh

# EXPOSE ne publie rien et n'ouvre rien : c'est une note laissée à qui lira
# l'image. Seul le -p de docker run branche vraiment un port sur ta machine.
EXPOSE 6080

CMD ["/usr/local/bin/start.sh"]
