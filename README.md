# Forgejo CI — `build-image`

Image cliente légère **sans démon** destinée au runner `forgejo_runner_sock` (socket
`podman.sock` monté par le runner dans le job).

## Base & outils

- Base : `ghcr.io/studyfranco/docker-forgejo-ci:common` (`git`, `tar`, `gzip`, `nodejs`, `USER ci` UID `10001`)
- Paquets Debian ajoutés : `podman-remote`, `jq`
- Vérification hors-ligne au build : versions de `git`, `node`, `podman-remote`, `jq`, et absence
  de `ssh`, `sudo`, `npm`, `curl`, `wget`, `docker`, `dockerd`, `podman`.

## Usage typique

```sh
podman-remote --url=unix:///var/run/docker.sock build -t my-image:ci .
```
