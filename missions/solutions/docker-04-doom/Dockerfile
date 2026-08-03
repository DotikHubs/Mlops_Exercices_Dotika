FROM debian:bookworm-slim

RUN apt-get update && apt-get install -y --no-install-recommends \
      chocolate-doom xvfb x11vnc novnc websockify procps \
    && ln -sf /usr/share/novnc/vnc.html /usr/share/novnc/index.html \
    && rm -rf /var/lib/apt/lists/*

# Même raison qu'en mission 03 : chocolate-doom est un jeu, donc dans
# /usr/games, donc hors du PATH par défaut.
ENV PATH="/usr/games:${PATH}"

COPY start.sh /usr/local/bin/start.sh
RUN chmod +x /usr/local/bin/start.sh

EXPOSE 6080

CMD ["/usr/local/bin/start.sh"]
