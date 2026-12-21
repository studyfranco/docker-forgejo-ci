# syntax=docker/dockerfile:1
ARG CHANNEL=stable
FROM docker:29-cli AS tools
FROM node:24-trixie-slim AS node
FROM ghcr.io/studyfranco/docker-baseimages-debian:${CHANNEL}
ARG CHANNEL
LABEL org.opencontainers.image.title="Docker CI for Forgejo" \
      org.opencontainers.image.description="Debian job environment with Node, Docker CLI, Buildx, Compose and jq" \
      org.opencontainers.image.base.name="ghcr.io/studyfranco/docker-baseimages-debian:${CHANNEL}"

RUN set -eu; \
    apt-get update; \
    DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
      bash ca-certificates coreutils curl git gzip jq libatomic1 libstdc++6 \
      openssh-client python3 tar unzip xz-utils zstd; \
    rm -rf /var/lib/apt/lists/*

COPY --from=node /usr/local/bin/node /usr/local/bin/node
COPY --from=tools /usr/local/bin/docker /usr/local/bin/docker
COPY --from=tools /usr/local/libexec/docker/cli-plugins/ /usr/local/libexec/docker/cli-plugins/
COPY --chmod=755 scripts/ci-doctor /usr/local/bin/ci-doctor
RUN ci-doctor --tools
CMD ["/bin/bash"]
