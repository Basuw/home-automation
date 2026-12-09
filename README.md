# Home Automation

Système domotique complet avec ESP32, contrôle d'éclairage RGB et monitoring de capteurs.

## Contenu

Voir le README complet dans le dossier `Domotic/`

## Démarrage rapide

1. Installer Traefik (reverse proxy + certificats) : voir [traefik/README.md](traefik/README.md)
2. Puis :

```bash
cd Domotic
cp .env.example .env
nano .env  # Configurer DOMAIN, sous-domaines, mots de passe
./deploy.sh
```

Chaque service est exposé sur Internet ou uniquement via Tailscale selon son label `entrypoints`.
