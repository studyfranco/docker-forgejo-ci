# Forgejo CI images

Each image branch contains a standalone Dockerfile. Build with `docker build --pull .`
on that branch. The default branch hosts the workflows and runner examples.

| Branch / GHCR tag | Base | Purpose |
| --- | --- | --- |
| stable, testing | Debian slim of the same suite | Docker CLI and Buildx, no daemon |
| common | debian:testing-slim | Git, Node.js, Python, non-root CI user |
| rust | common | Rust compiler, Cargo, Clippy, rustfmt |
| web | common | Playwright, Chromium, Firefox, FFmpeg |
| e2e | web | Debian Rust, audit and integration tools |

Install tools from Debian with mandatory dependencies only. Node.js follows the
suite (currently 20 on stable and 24 on testing). E2E inherits Web and installs
the Rust packages independently. Exceptions are Python Playwright and its matching
browsers, check-jsonschema and the checksum-verified amd64 Hadolint binary.

GitHub Actions publishes signed images under `ghcr.io/studyfranco/docker-forgejo-ci`.
Docker builds the three bases. Docker second publishes Rust and Web in parallel,
and Docker third builds E2E after both succeed. Push an image branch or manually start Docker on common to refresh the set.
PRs build the proposed Dockerfile without publishing. Parent tags are resolved
at build time. For reproducible deployments pin the runner image by digest.

See the runner examples on common. Keep Docker access isolated from untrusted jobs.
The Rust, Web and E2E profiles need no Docker socket. Browser checks run offline
during the build. Run project-specific integration tests in the consuming repository.
