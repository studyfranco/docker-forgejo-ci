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
