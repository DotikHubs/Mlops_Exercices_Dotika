# Complète les lignes marquées TODO, puis construis l'image :
#   docker build -t tetris:1.0 .

# TODO : une image Debian minimale. Celle des exemples de ce dépôt.
FROM ___

# Installe le jeu. Cette ligne t'est donnée : elle mérite d'être lue plutôt
# qu'écrite. Le && enchaîne les commandes dans UNE seule couche d'image, et le
# rm final jette l'index des paquets — inutile une fois l'installation faite,
# et lourd. Une image se soigne comme un bagage : on n'emporte pas la valise
# du magasin.
RUN apt-get update && apt-get install -y --no-install-recommends vitetris \
    && rm -rf /var/lib/apt/lists/*

# TODO : Debian range les jeux dans un dossier que le PATH d'un conteneur
#        minimal ne contient pas. Ajoute ce dossier devant le PATH existant.
#        Forme attendue : ENV PATH="<le dossier>:${PATH}"
#        (si tu ne vois pas lequel, l'étape 2 du README te le fait trouver)
___

# Dit au programme à quel type de terminal il parle. Sans cette ligne, vitetris
# suppose le terminal le plus pauvre et s'affiche en noir et blanc.
ENV TERM=xterm-256color

# TODO : la commande lancée au démarrage du conteneur. Le binaire s'appelle
#        comme le paquet installé plus haut. Forme JSON : CMD ["..."]
___
