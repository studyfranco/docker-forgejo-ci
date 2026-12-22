# syntax=docker/dockerfile:1
ARG COMMON_IMAGE=ghcr.io/studyfranco/docker-forgejo-ci:common
FROM ${COMMON_IMAGE}
USER root
ENV PLAYWRIGHT_BROWSERS_PATH=/opt/browsers PATH="/opt/web/bin:${PATH}"
# Let Debian resolve the matching codec libraries for FFmpeg.
RUN apt-get update \
    && apt-get install -y --no-install-recommends ffmpeg python3-venv fonts-liberation fonts-noto-color-emoji \
        libgtk-3-0t64 libasound2t64 libcups2t64 libdbus-glib-1-2 libnss3 \
        libegl1 libgl1 libgbm1 libx11-xcb1 libxss1 libxtst6 \
    && rm -rf /var/lib/apt/lists/* /var/log/apt/*
RUN python3 -m venv --system-site-packages /opt/web \
    && /opt/web/bin/pip install --no-cache-dir playwright==1.66.1
RUN playwright install chromium firefox && chmod -R a+rX /opt/browsers
USER ci
RUN --network=none ffmpeg -version
RUN --network=none python3 - <<'PY'
from playwright.sync_api import sync_playwright, expect
with sync_playwright() as pw:
    for engine in (pw.chromium, pw.firefox):
        browser = engine.launch()
        for width in (390, 1440):
            page = browser.new_page(viewport={"width": width, "height": 844}, has_touch=width == 390)
            page.set_content('<button onclick="this.textContent=42">Test</button>')
            button = page.get_by_role("button")
            button.tap() if width == 390 else button.click()
            expect(button).to_have_text("42")
            page.close()
        browser.close()
PY
