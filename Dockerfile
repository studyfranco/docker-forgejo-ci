# syntax=docker/dockerfile:1
ARG WEB_IMAGE=ghcr.io/studyfranco/docker-forgejo-ci:web
FROM ${WEB_IMAGE}
USER root
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        rustc cargo rust-clippy rustfmt cargo-audit gcc libc6-dev make cmake pkg-config \
        jq curl shellcheck util-linux docker-compose ansible-core \
        python3-cryptography python3-websockets python3-html5lib python3-tinycss2 \
    && rm -rf /var/lib/apt/lists/* /var/log/apt/*
# These two tools have no package in Debian testing/main.
RUN python3 -m pip install --no-cache-dir --break-system-packages --ignore-installed check-jsonschema
RUN curl -fsSL https://github.com/hadolint/hadolint/releases/download/v2.12.0/hadolint-Linux-x86_64 -o /usr/local/bin/hadolint \
    && echo '56de6d5e5ec427e17b74fa48d51271c7fc0d61244bf5c90e828aab8362d55010  /usr/local/bin/hadolint' | sha256sum -c - \
    && chmod 755 /usr/local/bin/hadolint
USER ci
RUN --network=none cargo audit --version && cargo --version && docker-compose version \
    && hadolint --version && shellcheck --version && ansible-playbook --version \
    && check-jsonschema --version && python3 -c "import playwright, cryptography, websockets, html5lib, tinycss2"
