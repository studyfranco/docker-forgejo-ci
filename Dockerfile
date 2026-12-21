# syntax=docker/dockerfile:1
ARG CHANNEL=stable
FROM docker:29-cli AS tools
FROM node:24-trixie-slim AS node
FROM rust:1-slim-trixie AS compiler
RUN rustup component add clippy rustfmt && cp -a "$(rustc --print sysroot)" /toolchain

FROM debian:${CHANNEL}-slim AS common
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

FROM common AS web
ENV PLAYWRIGHT_BROWSERS_PATH=/opt/browsers PATH="/opt/web/bin:${PATH}"
RUN apt-get update && apt-get install -y --no-install-recommends python3-venv \
    && python3 -m venv /opt/web \
    && /opt/web/bin/pip install --no-cache-dir playwright==1.66.1 \
    && playwright install --with-deps chromium firefox \
    && chmod -R a+rX /opt/browsers \
    && rm -rf /var/lib/apt/lists/* \
    && useradd --create-home --uid 10001 ci
COPY scripts/web-check.py /opt/web-check.py
ENV HOME=/home/ci
USER ci
RUN --network=none ci-doctor --web

FROM compiler AS audit
RUN cargo install --locked --version 0.22.2 cargo-audit

FROM hadolint/hadolint:v2.12.0 AS linter
FROM web AS e2e
USER root
RUN apt-get update && apt-get install -y --no-install-recommends \
    gcc libc6-dev make pkg-config libssl-dev jq curl shellcheck util-linux \
    && rm -rf /var/lib/apt/lists/* \
    && /opt/web/bin/pip install --no-cache-dir 'cryptography>=46' 'websockets>=15' \
       html5lib==1.1 'tinycss2>=1.4,<2' check-jsonschema ansible-core
COPY --from=compiler /toolchain /opt/rust
COPY --from=audit /usr/local/cargo/bin/cargo-audit /usr/local/bin/
COPY --from=linter /bin/hadolint /usr/local/bin/
COPY --from=tools /usr/local/libexec/docker/cli-plugins/docker-compose /usr/local/bin/docker-compose
ENV PATH="/opt/rust/bin:${PATH}"
USER ci
RUN --network=none ci-doctor --e2e

FROM common AS docker
RUN apt-get update && apt-get install -y --no-install-recommends jq \
    && rm -rf /var/lib/apt/lists/*
COPY --from=tools /usr/local/bin/docker /usr/local/bin/docker
COPY --from=tools /usr/local/libexec/docker/cli-plugins/docker-buildx /usr/local/libexec/docker/cli-plugins/docker-buildx
RUN ci-doctor --tools && ! command -v rustc && ! docker compose version
