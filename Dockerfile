# syntax=docker/dockerfile:1
ARG WEB_IMAGE=ghcr.io/studyfranco/docker-forgejo-ci:web
ARG RUST_IMAGE=ghcr.io/studyfranco/docker-forgejo-ci:rust
FROM ${RUST_IMAGE} AS rust
FROM rust AS audit
USER root
RUN cargo install --locked --version 0.22.2 --root /audit cargo-audit
FROM docker:29-cli AS tools
FROM hadolint/hadolint:v2.12.0 AS linter

FROM ${WEB_IMAGE}
USER root
RUN apt-get update \
    && apt-get install -y --no-install-recommends gcc libc6-dev make cmake pkg-config jq curl shellcheck util-linux \
    && rm -rf /var/lib/apt/lists/* /var/log/apt/*
RUN /opt/web/bin/pip install --no-cache-dir 'cryptography>=46' 'websockets>=15' \
      html5lib==1.1 'tinycss2>=1.4,<2' check-jsonschema ansible-core
COPY --from=rust /opt/rust /opt/rust
COPY --from=audit /audit/bin/cargo-audit /usr/local/bin/
COPY --from=linter /bin/hadolint /usr/local/bin/
COPY --from=tools /usr/local/libexec/docker/cli-plugins/docker-compose /usr/local/bin/docker-compose
ENV PATH="/opt/rust/bin:${PATH}"
USER ci
RUN --network=none cargo audit --version && cargo --version && docker-compose version \
    && hadolint --version && shellcheck --version && ansible-playbook --version \
    && check-jsonschema --version && python3 -c "import playwright, cryptography, websockets, html5lib, tinycss2"
