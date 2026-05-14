# =============================================================
# Love2D 11.5 — Build + Serve
# Change GAME_NAME to your game's name
# =============================================================
FROM debian:bookworm-slim

ARG GAME_NAME="Rpg Survivor"
ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y \
    wget unzip zip curl \
    python3 \
    lighttpd \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /build

# ---- Install boon ----
# RUN wget -q https://github.com/camchenry/boon/releases/download/v0.4.0/boon-linux-amd64.zip \
    # -O boon.zip && unzip -q boon.zip && chmod +x boon && mv boon /usr/local/bin/boon

COPY boon /build/boon
COPY Boon.toml /build/Boon.toml
# ---- Download Love2D via boon ----
RUN ./boon love download 11.5

# ---- Copy game source + build all native targets ----
COPY src/ /build/src/
RUN ./boon build src 

# ---- Clone love-web-builder + build web version ----
RUN wget -q https://github.com/rozenmad/love-web-builder/archive/refs/heads/main.zip \
    -O lwb.zip && unzip -q lwb.zip

RUN cd love-web-builder-main&&python3 build.py  -n "Rpg Survivor"  \
    ../release/Rpg_Survivor.love \
    /var/www/html/play 
RUN cd ..

# ---- Copy builds to serve ----
RUN cp -r release/ /var/www/html/downloads/

COPY index.html /var/www/html/index.html

RUN apt-get update && apt-get install -y wget unzip zip curl python3 busybox-static \
    && rm -rf /var/lib/apt/lists/*

# ... build steps unchanged ...

EXPOSE 3000
CMD ["busybox", "httpd", "-f", "-v", "-p", "3000", "-h", "/var/www/html"]
