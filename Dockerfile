# syntax=docker/dockerfile:1
ARG WEB_IMAGE=ghcr.io/studyfranco/docker-forgejo-ci:web
FROM ${WEB_IMAGE}
USER root
ARG DEBIAN_FRONTEND=noninteractive
RUN set -eu \
    && apt-get update \
    && apt-get install -y --no-install-recommends \
        rustc cargo rust-clippy rustfmt cargo-audit gcc libc6-dev make cmake pkg-config \
        ipset iptables jq curl shellcheck util-linux docker-compose ansible-core \
        python3-cryptography python3-websockets python3-html5lib python3-tinycss2 \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/* /var/log/apt/*
USER ci
# check-jsonschema has no package in Debian testing/main.
RUN python3 -m pip install --no-cache-dir check-jsonschema
RUN --network=none test "$(id -u)" != 0 && command -v ipset && iptables --version
RUN --network=none python3 -m pip check
RUN --network=none cargo audit --version && cargo --version && docker-compose version \
    && shellcheck --version && ansible-playbook --version \
    && check-jsonschema --version && python3 -c "import playwright, cryptography, websockets, html5lib, tinycss2"
