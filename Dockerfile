# syntax=docker/dockerfile:1
ARG COMMON_IMAGE=ghcr.io/studyfranco/docker-forgejo-ci:common
FROM rust:1-slim-trixie AS compiler
RUN rustup component add clippy rustfmt && cp -a "$(rustc --print sysroot)" /toolchain

FROM ${COMMON_IMAGE}
USER root
RUN apt-get update \
    && apt-get install -y --no-install-recommends gcc libc6-dev \
    && rm -rf /var/lib/apt/lists/* /var/log/apt/*
COPY --from=compiler /toolchain /opt/rust
ENV PATH="/opt/rust/bin:${PATH}"
USER ci
RUN --network=none cargo fmt --version && cargo clippy --version \
    && echo "fn main() {}" | rustc - -o /tmp/check && /tmp/check && rm /tmp/check
