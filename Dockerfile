# syntax=docker/dockerfile:1
FROM node:24-trixie-slim AS node
FROM debian:testing-slim AS common
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates git python3 tar gzip libatomic1 libstdc++6 \
    && rm -rf /var/lib/apt/lists/* /var/log/apt/* \
    && useradd --create-home --uid 10001 ci
COPY --from=node /usr/local/bin/node /usr/local/bin/node
RUN for tool in ssh sshd scp sudo npm npx curl wget docker dockerd; do \
      if command -v "$tool"; then exit 1; fi; done
ENV HOME=/home/ci
USER ci
RUN --network=none git --version && node --version && python3 --version && test "$(id -u)" != 0
CMD ["/bin/bash"]
