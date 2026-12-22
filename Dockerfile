# syntax=docker/dockerfile:1

FROM node:24-trixie-slim AS node

FROM rust:1-slim-trixie AS compiler
RUN rustup component add clippy rustfmt && cp -a "$(rustc --print sysroot)" /toolchain

FROM debian:testing-slim AS common
RUN apt-get update && apt-get install -y --no-install-recommends \
    bash ca-certificates git gzip libatomic1 libstdc++6 python3 tar \
    && rm -rf /var/lib/apt/lists/*
COPY --from=node /usr/local/bin/node /usr/local/bin/node
COPY --chmod=755 scripts/ci-doctor /usr/local/bin/ci-doctor
RUN for tool in ssh sshd scp sudo npm npx curl wget dockerd; do \
      if command -v "$tool"; then exit 1; fi; done
CMD ["/bin/bash"]

FROM common AS rust
RUN apt-get update && apt-get install -y --no-install-recommends gcc libc6-dev \
    && rm -rf /var/lib/apt/lists/* && useradd --create-home --uid 10001 ci
COPY --from=compiler /toolchain /opt/rust
ENV PATH="/opt/rust/bin:${PATH}" HOME=/home/ci
USER ci
RUN --network=none ci-doctor --rust
