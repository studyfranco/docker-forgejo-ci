# syntax=docker/dockerfile:1
FROM ghcr.io/studyfranco/docker-forgejo-ci:common
ARG DEBIAN_FRONTEND=noninteractive
USER root
RUN set -eu \
    && apt-get update \
    && apt-get install -y --no-install-recommends podman-remote jq \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/* /var/log/apt/*
RUN for tool in ssh sshd scp sudo npm npx curl wget docker dockerd podman; do \
      if command -v "$tool"; then exit 1; fi; done
USER ci
RUN --network=none git --version && node --version && podman-remote --version && jq --version && test "$(id -u)" != 0
CMD ["/bin/bash"]
