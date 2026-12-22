# syntax=docker/dockerfile:1

FROM node:24-trixie-slim AS node

FROM debian:testing-slim AS common
RUN apt-get update && apt-get install -y --no-install-recommends \
    bash ca-certificates git gzip libatomic1 libstdc++6 python3 tar \
    && rm -rf /var/lib/apt/lists/*
COPY --from=node /usr/local/bin/node /usr/local/bin/node
COPY --chmod=755 scripts/ci-doctor /usr/local/bin/ci-doctor
RUN for tool in ssh sshd scp sudo npm npx curl wget dockerd; do \
      if command -v "$tool"; then exit 1; fi; done
CMD ["/bin/bash"]

FROM common AS web
ENV PLAYWRIGHT_BROWSERS_PATH=/opt/browsers PATH="/opt/web/bin:${PATH}"
# Playwright's Debian 13 dependency list hardcodes libavcodec61.
# Follow Testing's available FFmpeg ABI and use its time64 ALSA package.
RUN apt-get update \
    && codec="$(apt-cache pkgnames | grep -Ex 'libavcodec[0-9]+' | sort -V | tail -1)" \
    && test -n "$codec" \
    && apt-get install -y --no-install-recommends "$codec" \
      fonts-freefont-ttf fonts-ipafont-gothic fonts-liberation fonts-noto-color-emoji \
      fonts-tlwg-loma-otf fonts-unifont fonts-wqy-zenhei libasound2t64 \
      libatk-bridge2.0-0t64 libatk1.0-0t64 libatspi2.0-0t64 libcairo-gobject2 \
      libcairo2 libcups2t64 libdbus-1-3 libdbus-glib-1-2 libdrm2 libegl1 \
      libfontconfig1 libfreetype6 libgbm1 libgdk-pixbuf-2.0-0 libgl1 libglib2.0-0t64 \
      libgtk-3-0t64 libharfbuzz0b libnspr4 libnss3 libpango-1.0-0 libpangocairo-1.0-0 \
      libx11-6 libx11-xcb1 libxcb-shm0 libxcb1 libxcomposite1 libxcursor1 libxdamage1 \
      libxext6 libxfixes3 libxi6 libxkbcommon0 libxrandr2 libxrender1 libxss1 libxtst6 \
      python3-venv \
    && rm -rf /var/lib/apt/lists/*
RUN python3 -m venv /opt/web \
    && /opt/web/bin/pip install --no-cache-dir playwright==1.66.1
RUN playwright install chromium firefox \
    && chmod -R a+rX /opt/browsers \
    && useradd --create-home --uid 10001 ci
COPY scripts/web-check.py /opt/web-check.py
ENV HOME=/home/ci
USER ci
RUN --network=none ci-doctor --web
