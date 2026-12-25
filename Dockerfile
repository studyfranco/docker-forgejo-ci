# syntax=docker/dockerfile:1
ARG COMMON_IMAGE=ghcr.io/studyfranco/docker-forgejo-ci:common
FROM ${COMMON_IMAGE}
USER root
ARG DEBIAN_FRONTEND=noninteractive
RUN set -eu \
    && apt-get update \
    && apt-get install -y --no-install-recommends rustc cargo rust-clippy rustfmt cargo-audit gcc libc6-dev \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/* /var/log/apt/*
USER ci
RUN --network=none cargo fmt --version && cargo clippy --version \
    && echo "fn main() {}" | rustc - -o /tmp/check && /tmp/check && rm /tmp/check
