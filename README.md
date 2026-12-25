# Forgejo CI images

Each image branch contains a standalone Dockerfile. Build with `docker build --pull .`
on that branch. The default branch (`common`) hosts the GitHub Actions workflows and runner examples.

| Branch / GHCR tag | Base | Purpose |
| --- | --- | --- |
| podman | docker-baseimages-debian:testing-minimal | Rootless Podman service (`unix:///run/api/podman.sock`) |
| build-image | common | Image builder client (`podman-remote`, `jq`), no daemon |
| common | docker-baseimages-debian:testing-minimal | Git, Node.js, non-root CI user |
| rust | common | Rust compiler, Cargo, Clippy, rustfmt |
| python | common | Python and pip in a writable virtual environment |
| web | python | Playwright, Chromium, Firefox, FFmpeg |
| e2e | web | Rust, audit, ipset, iptables and integration tools |

Install tools from Debian with mandatory dependencies only. Node.js follows the
suite (currently 24 on testing). E2E inherits Web and installs the Rust packages
independently. Exceptions are Python Playwright, its patched Firefox and check-jsonschema.
Use `pw.chromium.launch(executable_path="/usr/bin/chromium")` for Debian Chromium.
Use `python3 -m pip install --no-cache-dir -r requirements.txt` as ci. The venv
inherits Debian Python packages. Python is no longer guaranteed in common or rust.
E2E includes the firewall commands without sudo or extra capabilities. For actual
rule changes, use a separate disposable network namespace with NET_ADMIN on a
trusted, isolated runner. Never grant this to ordinary browser jobs.

Each Dockerfile checks its own tools offline. Web exercises clicks and taps on both
browsers. E2E checks the integration tools without mounting a Docker socket.
Dockerfile linting is optional and is outside the runtime image.

GitHub Actions publishes signed images under `ghcr.io/studyfranco/docker-forgejo-ci`
using four chained workflows (same layout as `games-docker`):
1. **Docker** (`docker-publish.yml`, from `testing-minimal`): `common`, `podman`
2. **Docker second** (`docker-publish-second.yml`, from `common`): `python`, `build-image`, `rust`
3. **Docker third** (`docker-publish-third.yml`, from `python`): `web`
4. **Docker fourth** (`docker-publish-fourth.yml`, from `web`): `e2e`

Push an image branch, dispatch **Docker**, or let the weekly schedule run to refresh
the set. PRs build the proposed Dockerfile without publishing. Parent tags are resolved
at build time. For reproducible deployments pin the runner image by digest.

## Rootless Podman service

The `podman` branch provides a standalone rootless Podman engine image for
Forgejo CI runners. It uses `docker-baseimages-debian:testing-minimal` with `podman`,
`uidmap` (keeping Debian's setuid `newuidmap`/`newgidmap`), `slirp4netns`, `fuse-overlayfs`
and `aardvark-dns`, configured with `cgroupfs`, `cgroups="disabled"`,
`default_rootless_network_cmd="slirp4netns"` and subordinate IDs `100000-165535`.

Runtime UID/GID (`PUID`/`PGID`) are injected via read-only `/etc/passwd` and
`/etc/group` files with a `tmpfs` `/run/engine`. The outer Docker service runs
`init: true` (so `podman` does not reexec as PID 1) and `privileged: true` so
nested rootless user namespaces (`newuidmap`/`newgidmap` setuid) and
`fuse-overlayfs` work on Linux hosts/CI, while the Podman daemon itself runs as
non-root `PUID:PGID`.

Pair two isolated instances (`nosock` without socket exposed in jobs, and `sock`
for trusted `build-image` jobs with `capacity: 1`). Treat socket access as full
control of the nested engine and never share the `sock` instance with untrusted jobs.

## Image builds (`build-image`)

The `build-image` branch is a lightweight, daemonless client image for the `sock`
runner. It provides `podman-remote`, `git`, `tar`, `gzip`, `nodejs` (for Forgejo JS
actions such as `actions/checkout`) and `jq`, running as non-root `ci` (UID `10001`).

## Last Update
2026-12-25
