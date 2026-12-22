# syntax=docker/dockerfile:1
FROM debian:stable-slim
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates git python3 tar gzip nodejs jq docker-cli docker-buildx \
    && rm -rf /var/lib/apt/lists/* /var/log/apt/*
RUN for tool in ssh sshd scp sudo npm npx curl wget dockerd; do \
      if command -v "$tool"; then exit 1; fi; done
CMD ["/bin/bash"]

RUN --network=none node --version && docker --version && docker buildx version && jq --version && ! command -v rustc && ! docker compose version
