#!/bin/bash

# Déploiement Home Automation derrière Traefik
# Usage: ./deploy.sh
#
# Traefik (../traefik) gère le routage et les certificats : plus de nginx/certbot.

set -e

cd "$(dirname "$0")"
TRAEFIK_DIR="../traefik"

echo "🚀 Déploiement Home Automation"

if ! command -v docker &> /dev/null; then
    echo "❌ Docker non installé"
    exit 1
fi

for f in .env "$TRAEFIK_DIR/.env"; do
    if [ ! -f "$f" ]; then
        echo "❌ Fichier $f manquant (copiez le .env.example correspondant)"
        exit 1
    fi
done

if [ ! -f "$TRAEFIK_DIR/letsencrypt/acme.json" ] || ! docker network inspect shared-network > /dev/null 2>&1; then
    echo "❌ Hôte non préparé. Lancez d'abord : sudo $TRAEFIK_DIR/setup-host.sh"
    exit 1
fi

# Vérifier traefik/.env AVANT de toucher aux conteneurs existants
for var in DOMAIN ACME_EMAIL LAN_IP TAILSCALE_IP OVH_ENDPOINT OVH_APPLICATION_KEY OVH_APPLICATION_SECRET OVH_CONSUMER_KEY; do
    value=$(grep -E "^${var}=" "$TRAEFIK_DIR/.env" | cut -d'=' -f2-)
    if [ -z "$value" ] || [[ "$value" == *"XX"* ]] || [[ "$value" == *"X.Y.Z"* ]] || [[ "$value" == "votre-email"* ]]; then
        echo "❌ $TRAEFIK_DIR/.env : $var non renseigné"
        exit 1
    fi
done
if ! (cd "$TRAEFIK_DIR" && docker compose config -q); then
    echo "❌ $TRAEFIK_DIR/docker-compose.yml invalide"
    exit 1
fi

echo "📁 Dossiers Mosquitto..."
mkdir -p mosquitto/data mosquitto/log
chmod -R 777 mosquitto/data mosquitto/log 2>/dev/null || true

echo "📁 Fichiers Home Assistant..."
mkdir -p homeassistant/themes
[ -f homeassistant/automations.yaml ] || echo "[]" > homeassistant/automations.yaml
[ -f homeassistant/scripts.yaml ] || touch homeassistant/scripts.yaml
[ -f homeassistant/scenes.yaml ] || echo "[]" > homeassistant/scenes.yaml

for var in DBGATE_LOGIN DBGATE_PASSWORD; do
    if ! grep -qE "^${var}=.+" .env; then
        echo "❌ .env : $var non renseigné (accès à l'interface DbGate)"
        exit 1
    fi
done

# Migration : les anciens nginx-proxy/certbot occupent les ports 80/443
for old in nginx-proxy certbot; do
    if docker ps -a --format '{{.Names}}' | grep -q "^${old}$"; then
        echo "🗑️ Suppression de l'ancien conteneur $old (remplacé par Traefik)"
        docker rm -f "$old"
    fi
done
crontab -l 2>/dev/null | grep -v "certbot renew" | crontab - 2>/dev/null || true

echo "🔄 Phase 1: Traefik..."
(cd "$TRAEFIK_DIR" && docker compose up -d)

echo "🔄 Phase 2: Bases de données..."
docker compose up -d db nextcloud-db
sleep 30

echo "🔄 Phase 3: Services..."
docker compose up -d --remove-orphans

DOMAIN=$(grep -E '^DOMAIN=' .env | cut -d'=' -f2)
echo ""
echo "🎉 Déploiement terminé !"
echo ""
echo "🔐 Certificat wildcard *.$DOMAIN : obtenu et renouvelé automatiquement par Traefik"
echo "   (premier lancement : ~1-2 min, suivre avec 'docker logs -f traefik')"
echo ""
echo "📋 Routes actives : https://traefik.$DOMAIN (via Tailscale)"
