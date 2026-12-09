#!/bin/bash
# Prépare l'hôte Ubuntu pour Traefik (à lancer une fois, avec sudo)
#
# 1. Permet à Docker de publier un port sur l'IP Tailscale même si tailscaled
#    n'est pas encore démarré au boot (sinon Traefik ne démarre pas).
# 2. Démarre Docker après Tailscale.
# 3. Crée le réseau partagé et le fichier de stockage des certificats.

set -e

if [ "$EUID" -ne 0 ]; then
    echo "❌ Lancez ce script avec sudo"
    exit 1
fi

echo "🔧 net.ipv4.ip_nonlocal_bind=1"
cat > /etc/sysctl.d/90-traefik-nonlocal-bind.conf << 'EOF'
net.ipv4.ip_nonlocal_bind = 1
net.ipv6.ip_nonlocal_bind = 1
EOF
sysctl --system > /dev/null

echo "🔧 Docker démarre après tailscaled"
mkdir -p /etc/systemd/system/docker.service.d
cat > /etc/systemd/system/docker.service.d/after-tailscale.conf << 'EOF'
[Unit]
After=tailscaled.service
Wants=tailscaled.service
EOF
systemctl daemon-reload

echo "🔧 Réseau Docker shared-network"
docker network inspect shared-network > /dev/null 2>&1 || docker network create shared-network

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
echo "🔧 Fichier acme.json"
mkdir -p "$SCRIPT_DIR/letsencrypt"
touch "$SCRIPT_DIR/letsencrypt/acme.json"
chmod 600 "$SCRIPT_DIR/letsencrypt/acme.json"

echo "✅ Hôte prêt."
