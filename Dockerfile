# syntax=docker/dockerfile:1
ARG COMMON_IMAGE=ghcr.io/studyfranco/docker-forgejo-ci:common
FROM rust:1-slim-trixie AS compiler
RUN rustup component add clippy rustfmt && cp -a "$(rustc --print sysroot)" /toolchain

FROM ${COMMON_IMAGE}
USER root
RUN install-debian gcc libc6-dev
COPY --from=compiler /toolchain /opt/rust
ENV PATH="/opt/rust/bin:${PATH}"
USER ci
RUN --network=none ci-doctor --rust
