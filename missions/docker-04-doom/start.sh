#!/bin/sh
# Le démarrage du conteneur. Fourni : lis-le, ne le modifie pas.
#
# Quatre programmes doivent tourner ensemble pour qu'un jeu écrit en 1993
# s'affiche dans ton navigateur. Chacun ne parle qu'à son voisin :
#
#   Doom  ->  Xvfb  ->  x11vnc  ->  websockify  ->  ton navigateur
#   dessine   écran    traduit      emballe le      affiche
#             sans     l'écran      VNC dans du
#             écran    en VNC       WebSocket
#
set -e

# Quel fichier de données charger. L'image ne contient aucun WAD : c'est un
# volume qui l'apporte, et cette variable dit lequel prendre.
WAD="${WAD:-/wads/freedoom1.wad}"

if [ ! -f "$WAD" ]; then
  echo "──────────────────────────────────────────────────────────────"
  echo " Aucun WAD à $WAD"
  echo ""
  echo " Le moteur est dans l'image, les données du jeu n'y sont pas."
  echo " Monte un dossier contenant freedoom1.wad :"
  echo ""
  echo "   docker run -d -p 6080:6080 -v \"\$PWD/wads:/wads:ro\" doom:1.0"
  echo ""
  echo " L'étape 3 du README fabrique ce fichier."
  echo "──────────────────────────────────────────────────────────────"
  exit 1
fi

# 1. Un serveur graphique qui n'a pas d'écran. Il dessine en mémoire, dans un
#    display numéroté 99 — un conteneur n'a ni carte graphique ni moniteur.
Xvfb :99 -screen 0 640x480x24 &

# Xvfb met quelques dizaines de millisecondes à ouvrir sa socket. Démarrer Doom
# avant qu'elle existe le ferait échouer : on attend le fichier, plutôt que de
# parier sur un sleep arbitraire.
until [ -e /tmp/.X11-unix/X99 ]; do sleep 0.2; done

# 2. Le jeu, qui croit s'adresser à un vrai écran. SDL_AUDIODRIVER=dummy lui
#    évite de chercher une carte son que le conteneur n'a pas.
DISPLAY=:99 SDL_AUDIODRIVER=dummy chocolate-doom -iwad "$WAD" -window -geometry 640x400 &

# 3. Un serveur VNC qui filme ce display et le diffuse sur le port 5900.
#    -nopw : pas de mot de passe. Acceptable ici parce que 5900 n'est jamais
#    publié hors du conteneur ; à ne pas recopier sur une machine exposée.
x11vnc -display :99 -forever -nopw -quiet -shared -bg

# 4. Le pont VNC -> WebSocket, plus le service des pages de noVNC. C'est le
#    seul port publié, et le seul programme lancé avec exec : il prend la
#    place du script et devient le processus n° 1 du conteneur. Quand il
#    s'arrête, le conteneur s'arrête.
exec websockify --web /usr/share/novnc 6080 localhost:5900
