# Podman rootless pour Forgejo Runner

Image de service ghcr.io/studyfranco/docker-forgejo-ci:podman basée sur testing-minimal.
Le runner utilise DOCKER_HOST=unix:///run/engine/podman.sock en montant le volume /run/api du moteur sous /run/engine en lecture seule.
Garder container.docker_host à "-" pour les jobs. Ne jamais exposer le socket sur TCP.

UID et GID 2002. Stockage persistant dans /home/podman/.local/share/containers.
Le moteur imbriqué nécessite les espaces de noms utilisateur, les helpers setuid et les périphériques /dev/fuse et /dev/net/tun.
Les restrictions seccomp et AppArmor du moteur extérieur peuvent bloquer le démarrage.
Le service n’applique pas de limites cgroup internes. Limiter le conteneur extérieur.
Aucun accès au socket Docker hôte. Réserver le socket Podman au runner dédié.
