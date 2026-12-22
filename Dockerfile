# syntax=docker/dockerfile:1
ARG COMMON_IMAGE=ghcr.io/studyfranco/docker-forgejo-ci:common
FROM ${COMMON_IMAGE}
USER root
ENV PLAYWRIGHT_BROWSERS_PATH=/opt/browsers PATH="/opt/web/bin:${PATH}"
# Browser runtime interfaces only. APT resolves their dependency tree.
RUN apt-get update \
    && codec="$(apt-cache pkgnames | grep -Ex 'libavcodec[0-9]+' | sort -V | tail -1)" \
    && test -n "$codec" \
    && install-debian "$codec" python3-venv fonts-liberation fonts-noto-color-emoji \
      libgtk-3-0t64 libasound2t64 libcups2t64 libdbus-glib-1-2 libnss3 \
      libegl1 libgl1 libgbm1 libx11-xcb1 libxss1 libxtst6
RUN python3 -m venv /opt/web \
    && /opt/web/bin/pip install --no-cache-dir playwright==1.66.1
RUN playwright install chromium firefox && chmod -R a+rX /opt/browsers
COPY scripts/web-check.py /opt/web-check.py
USER ci
RUN --network=none ci-doctor --web
