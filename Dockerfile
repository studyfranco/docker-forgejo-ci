# syntax=docker/dockerfile:1
FROM node:24-trixie-slim AS node
FROM debian:testing-slim AS common
COPY --chmod=755 scripts/install-debian /usr/local/bin/
RUN install-debian ca-certificates git python3 tar gzip libatomic1 libstdc++6 \
    && useradd --create-home --uid 10001 ci
COPY --from=node /usr/local/bin/node /usr/local/bin/node
COPY --chmod=755 scripts/ci-doctor /usr/local/bin/
RUN for tool in ssh sshd scp sudo npm npx curl wget docker dockerd; do \
      if command -v "$tool"; then exit 1; fi; done
ENV HOME=/home/ci
USER ci
RUN --network=none ci-doctor --common
CMD ["/bin/bash"]
