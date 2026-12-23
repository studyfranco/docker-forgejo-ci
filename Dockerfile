# syntax=docker/dockerfile:1
ARG PYTHON_IMAGE=ghcr.io/studyfranco/docker-forgejo-ci:python
FROM ${PYTHON_IMAGE}
USER root
ENV PLAYWRIGHT_BROWSERS_PATH=/opt/browsers
ARG DEBIAN_FRONTEND=noninteractive
RUN set -eu \
    && apt-get update \
    && apt-get install -y --no-install-recommends chromium ffmpeg fonts-liberation fonts-noto-color-emoji \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/* /var/log/apt/*
RUN install -d -o ci -g ci /opt/browsers
USER ci
# Python Playwright is absent from testing/main. Its Firefox requires upstream patches.
RUN python3 -m pip install --no-cache-dir playwright \
    && python3 -m playwright install firefox
RUN --network=none python3 -m pip check
RUN --network=none ffmpeg -version
RUN --network=none python3 - <<'PY'
from playwright.sync_api import sync_playwright, expect
with sync_playwright() as pw:
    for engine in (pw.chromium, pw.firefox):
        browser = engine.launch(executable_path="/usr/bin/chromium" if engine == pw.chromium else None)
        for width in (390, 1440):
            page = browser.new_page(viewport={"width": width, "height": 844}, has_touch=width == 390)
            page.set_content('<button onclick="this.textContent=42">Test</button>')
            button = page.get_by_role("button")
            button.tap() if width == 390 else button.click()
            expect(button).to_have_text("42")
            page.close()
        browser.close()
PY
