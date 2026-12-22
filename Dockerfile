# syntax=docker/dockerfile:1
FROM debian:testing-slim
ARG DEBIAN_FRONTEND=noninteractive
RUN set -eu \
    && apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates git python3 tar gzip nodejs \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/* /var/log/apt/* \
    && useradd --create-home --uid 10001 ci
RUN for tool in ssh sshd scp sudo npm npx curl wget docker dockerd; do \
      if command -v "$tool"; then exit 1; fi; done
ENV HOME=/home/ci
USER ci
RUN --network=none git --version && node --version && python3 --version && test "$(id -u)" != 0
CMD ["/bin/bash"]
