# Forgejo CI — `build-image`

Image cliente légère **sans démon** destinée au runner `forgejo_runner_sock` (socket
`podman.sock` monté par le runner dans le job).

## Base & outils

- Base : `ghcr.io/studyfranco/docker-baseimages-debian:testing-minimal`
- Paquets Debian : `git`, `tar`, `gzip`, `nodejs` (requis pour les actions JS Forgejo comme
  `actions/checkout`), `podman-remote`, `jq`
- Exécution : utilisateur non-root `ci` (UID `10001`)
- Vérification hors-ligne au build : versions de `git`, `node`, `podman-remote`, `jq`, et absence
  de `ssh`, `sudo`, `npm`, `curl`, `wget`, `docker`, `dockerd`, `podman`.

## Usage typique

```sh
podman-remote --url=unix:///var/run/docker.sock build -t my-image:ci .
```
