# Système Domotique - Home Automation

Système complet de domotique avec surveillance, gestion de données et interface web sécurisée.

## 🏗️ Architecture

- **API FastAPI** : API REST pour le contrôle domotique
- **Listener Service** : Écoute et traitement des données capteurs MQTT
- **Base de données PostgreSQL** : Stockage des données
- **MQTT Mosquitto** : Messagerie IoT
- **Grafana** : Visualisation et monitoring
- **DbGate** : Client web moderne pour PostgreSQL et MySQL
- **Home Assistant** : Plateforme domotique (réseau host, route dans `../traefik/dynamic/homeassistant.yml`)
- **Portainer** : Gestion conteneurs Docker
- **Nextcloud** : Stockage et partage de fichiers
- **Traefik** (stack séparée `../traefik`) : reverse proxy, certificats Let's Encrypt automatiques

## 🌐 URLs des services

Chaque service choisit sa visibilité avec le label `traefik.http.routers.<nom>.entrypoints`
dans `docker-compose.yml` : `public` (Internet), `tailscale` (VPN uniquement) ou `public,tailscale`.

| Service | URL | Visibilité |
|---|---|---|
| API | `https://${SUBDOMAIN_API}.${DOMAIN}` | public |
| Grafana | `https://${SUBDOMAIN_GRAFANA}.${DOMAIN}` | public |
| Nextcloud | `https://${SUBDOMAIN_NEXTCLOUD}.${DOMAIN}` | public |
| DbGate | `https://${SUBDOMAIN_DB}.${DOMAIN}` | tailscale |
| Home Assistant | `https://home.${DOMAIN}` | tailscale |
| Portainer | `https://${SUBDOMAIN_PORTAINER}.${DOMAIN}` | tailscale |
| Dashboard Traefik | `https://traefik.${DOMAIN}` | tailscale |

Applications externes (la4ldesdomes, capitalot, dae-optimizzer) : `../traefik/dynamic/external-apps.yml`.

## 📋 Prérequis

- Docker et Docker Compose installés
- Tailscale installé et connecté sur le serveur
- Traefik installé : voir [../traefik/README.md](../traefik/README.md)
- Ports redirigés par la box : 80, 443 (et 1883 si l'ESP32 est hors du réseau local)

## 🚀 Démarrage

```bash
cp .env.example .env
nano .env        # domaine, sous-domaines, mots de passe
./deploy.sh      # démarre Traefik puis tous les services
```

Ajouter ou changer la visibilité d'un service : modifier ses labels puis `docker compose up -d <service>`.
Traefik prend le changement en compte tout seul, sans redémarrage.

## 🔧 Maintenance

```bash
./maintenance.sh backup   # Sauvegarde les bases de données
./maintenance.sh restore  # Restaure depuis une sauvegarde
./maintenance.sh logs     # Affiche les logs de tous les services
./maintenance.sh status   # État de tous les conteneurs
```

## 📁 Structure du projet

```
Domotic/
├── .env                    # Configuration principale
├── .env.example            # Template de configuration
├── docker-compose.yml      # Services + labels Traefik
├── deploy.sh               # Script de déploiement
├── maintenance.sh          # Script de maintenance
├── api/                    # API FastAPI
├── services/               # Service listener MQTT
├── Data/                   # Scripts SQL d'initialisation
├── mosquitto/              # Configuration MQTT
└── grafana/                # Dashboards Grafana
```

## ⚠️ Problèmes courants

```bash
# Logs du reverse proxy
docker logs -f traefik

# Certificats
docker logs traefik 2>&1 | grep -i -E "acme|certificate"
```

Un service renvoie 404 : vérifier `traefik.enable=true`, le réseau `shared-network`
et que le sous-domaine pointe vers la bonne IP (publique ou Tailscale).
Les routes actives sont visibles sur `https://traefik.${DOMAIN}`.

## 🔒 Sécurité

- HTTPS partout, certificat wildcard renouvelé automatiquement par Traefik
- Outils d'administration (DbGate, Portainer, Home Assistant, dashboard Traefik) accessibles uniquement via Tailscale
- Traefik lit Docker via un proxy en lecture seule, pas via le socket brut

## 🔄 Mises à jour

```bash
docker compose pull
docker compose up -d
```
