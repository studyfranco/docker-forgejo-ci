# syntax=docker/dockerfile:1

FROM docker:29-cli AS tools

FROM node:24-trixie-slim AS node

FROM debian:stable-slim AS common
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates git python3 tar gzip libatomic1 libstdc++6 jq \
    && rm -rf /var/lib/apt/lists/* /var/log/apt/*
COPY --from=node /usr/local/bin/node /usr/local/bin/node
RUN for tool in ssh sshd scp sudo npm npx curl wget dockerd; do \
      if command -v "$tool"; then exit 1; fi; done
CMD ["/bin/bash"]

FROM common AS docker
COPY --from=tools /usr/local/bin/docker /usr/local/bin/docker
COPY --from=tools /usr/local/libexec/docker/cli-plugins/docker-buildx /usr/local/libexec/docker/cli-plugins/docker-buildx
RUN docker --version && docker buildx version && jq --version && ! command -v rustc && ! docker compose version
