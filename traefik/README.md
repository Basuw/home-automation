# Traefik : exposition des conteneurs

Traefik remplace nginx + certbot. Il lit les **labels Docker** des conteneurs pour créer les routes, et obtient et renouvelle tout seul un certificat wildcard `*.DOMAIN`.

## Public ou Tailscale : le label `entrypoints`

| Valeur | Accessible depuis |
|---|---|
| `public` | Internet (Freebox 80/443 → `LAN_IP`) |
| `tailscale` | Uniquement les appareils de ton tailnet (`TAILSCALE_IP:443`) |
| `public,tailscale` | Les deux |

**Sans label `entrypoints`, un routeur est en `tailscale`.** Un oubli ne rend donc jamais une appli publique.

Pourquoi c'est sûr : l'entrypoint `tailscale` n'écoute que sur l'IP Tailscale du serveur. La Freebox ne peut pas l'atteindre, même si quelqu'un connaît le sous-domaine. Un filtre d'IP Tailscale est ajouté en plus.

### DNS chez OVH
Le sous-domaine doit pointer vers la bonne IP :
- app `public` → enregistrement A vers ton **IP publique** (comme aujourd'hui) ;
- app `tailscale` → enregistrement A vers **TAILSCALE_IP** (`100.x.y.z`). Cette IP n'est joignable que depuis ton tailnet.

Astuce : un enregistrement `*` → `TAILSCALE_IP`, et des enregistrements explicites pour les apps publiques. Une nouvelle app est alors privée par défaut, sans toucher au DNS.

## Exposer un nouveau conteneur

Dans un compose (ou dans Portainer : *Labels* + réseau `shared-network`) :

```yaml
services:
  monapp:
    image: monapp:latest
    networks: [shared-network]
    labels:
      - traefik.enable=true
      - traefik.http.routers.monapp.entrypoints=tailscale   # ou public / public,tailscale
      - traefik.http.routers.monapp.rule=Host(`monapp.bastien-jacquelin.fr`)
      - traefik.http.services.monapp.loadbalancer.server.port=8080   # port interne

networks:
  shared-network:
    external: true
```

- Pas de `ports:` : rien n'est publié sur l'hôte, seul Traefik y accède.
- Le nom du routeur (`monapp`) doit être unique sur tout le serveur.
- Middlewares disponibles (`dynamic/middlewares.yml`) : `ratelimit-general@file`, `ratelimit-api@file`, `ratelimit-login@file`.
- Le certificat wildcard couvre déjà tous les sous-domaines : rien à faire côté HTTPS.

Changer la visibilité : modifie le label puis `docker compose up -d monapp`.

Les applis externes (la4ldesdomes, capitalot, dae-optimizzer) sont déclarées dans `dynamic/external-apps.yml`. Le mieux est de les passer en labels dans leurs propres compose, puis de les retirer de ce fichier.

## Installation (une fois)

1. **Clés API OVH** sur https://www.ovh.com/auth/api/createToken, avec les droits GET, POST et DELETE sur `/domain/zone/*`.
2. **Hôte** :
   ```bash
   cd traefik
   sudo ./setup-host.sh
   cp .env.example .env && nano .env
   ```
3. **Freebox** : redirections 80 et 443 vers `LAN_IP` (IP fixe en bail DHCP statique).
4. **DNS OVH** : `db`, `portainer`, `traefik` et `home` → `TAILSCALE_IP`. Les autres restent sur l'IP publique.
5. **Démarrage** : `cd ../Domotic && ./deploy.sh`

## Dépannage

- Dashboard (via Tailscale) : `https://traefik.DOMAIN`
- Logs : `docker logs -f traefik`
- Certificat : `docker logs traefik 2>&1 | grep -i -E "acme|certificate|ovh"`
- `bind: cannot assign requested address` au démarrage : `setup-host.sh` n'a pas été lancé, ou `TAILSCALE_IP` / `LAN_IP` est faux.
