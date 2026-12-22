# syntax=docker/dockerfile:1

FROM docker:29-cli AS tools

FROM node:24-trixie-slim AS node

FROM debian:stable-slim AS common
RUN apt-get update && apt-get install -y --no-install-recommends \
    bash ca-certificates git gzip libatomic1 libstdc++6 python3 tar \
    && rm -rf /var/lib/apt/lists/*
COPY --from=node /usr/local/bin/node /usr/local/bin/node
COPY --chmod=755 scripts/ci-doctor /usr/local/bin/ci-doctor
RUN for tool in ssh sshd scp sudo npm npx curl wget dockerd; do \
      if command -v "$tool"; then exit 1; fi; done
CMD ["/bin/bash"]

FROM common AS docker
RUN apt-get update && apt-get install -y --no-install-recommends jq \
    && rm -rf /var/lib/apt/lists/*
COPY --from=tools /usr/local/bin/docker /usr/local/bin/docker
COPY --from=tools /usr/local/libexec/docker/cli-plugins/docker-buildx /usr/local/libexec/docker/cli-plugins/docker-buildx
RUN ci-doctor --tools && ! command -v rustc && ! docker compose version
