# Podman rootless dans Docker

Une seule image pour différents comptes. Compose 2.24.4+ fournit les fichiers passwd et group en lecture seule. Définir PUID et PGID dans .env (valeurs par défaut 2002 et 2002). Choisir des entiers de 1 à 65534 réservés au service. Le compte podman dispose des identifiants subordonnés 100000 à 165535 dans le moteur. Éviter les chevauchements avec les comptes de l’hôte.

Exemple de préparation avec un fichier .env de confiance et le chemin par défaut, depuis le dossier Compose.

```sh
set -a
. ./.env
set +a
base="${PODMAN_ROOT:-/srv/dockerd/forgejo}/podman-$PUID-$PGID"
sudo install -d -m 700 -o "$PUID" -g "$PGID" "$base/api" "$base/home"
docker compose config --quiet
docker compose pull podman
docker compose up -d --wait podman
docker compose exec podman id
docker compose exec podman podman --remote --url=unix:///run/api/podman.sock run --rm docker.io/library/alpine:latest id
```

Changer les deux valeurs et préparer les nouveaux répertoires suffit. Les couches des anciens comptes restent sur disque. Ne jamais modifier récursivement leurs propriétaires.

Le runner monte uniquement le répertoire api sous /run/engine en lecture seule et utilise DOCKER_HOST=unix:///run/engine/podman.sock. Garder container.docker_host à "-" pour les jobs. L’accès au socket permet de piloter tout le moteur.
Le moteur imbriqué nécessite les namespaces utilisateur, les helpers setuid et les périphériques /dev/fuse et /dev/net/tun. Seccomp et AppArmor sont relâchés sur ce service. Réserver cette variante à une machine de confiance. Les cgroups internes sont désactivés.
