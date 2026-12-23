# syntax=docker/dockerfile:1
ARG COMMON_IMAGE=ghcr.io/studyfranco/docker-forgejo-ci:common
FROM ${COMMON_IMAGE}
USER root
ARG DEBIAN_FRONTEND=noninteractive
RUN set -eu \
    && apt-get update \
    && apt-get install -y --no-install-recommends python3 python3-venv \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/* /var/log/apt/*
USER ci
ENV VIRTUAL_ENV=/home/ci/venv
RUN --network=none python3 -m venv --system-site-packages "$VIRTUAL_ENV"
ENV PATH="${VIRTUAL_ENV}/bin:${PATH}"
RUN --network=none test "$(id -u)" != 0 && python3 -m pip check \
    && python3 -c "import os,sys; assert sys.prefix == os.environ['VIRTUAL_ENV']"
