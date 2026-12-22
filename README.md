# Docker CI for Forgejo

<div align="center">

[![Docker](https://github.com/studyfranco/docker-forgejo-ci/actions/workflows/docker-publish.yml/badge.svg)](https://github.com/studyfranco/docker-forgejo-ci/actions/workflows/docker-publish.yml)
[![Last commit](https://img.shields.io/github/last-commit/studyfranco/docker-forgejo-ci)](https://github.com/studyfranco/docker-forgejo-ci/commits/main)

</div>

A Debian job image for trusted Forgejo Actions builds on Linux amd64. GitHub Actions builds and signs it on hosted VMs. Forgejo Runner pulls it when a job requests the `docker`, `rust`, `web` or `e2e` label. The runner service and Docker daemon remain separate.

[Images](#images) · [First publication](#first-publication) · [Runner setup](#runner-setup) · [Verification](#verification) · [Troubleshooting](#troubleshooting)

## Images

Each image has its own branch and standalone Dockerfile. The branch name is the GHCR tag.
The default branch `main` holds shared workflows, scripts and runner examples.
Protect all seven branches. Merge shared changes from main into each image branch when ready.

[common](https://github.com/studyfranco/docker-forgejo-ci/blob/common/Dockerfile) · [stable](https://github.com/studyfranco/docker-forgejo-ci/blob/stable/Dockerfile) · [testing](https://github.com/studyfranco/docker-forgejo-ci/blob/testing/Dockerfile) · [rust](https://github.com/studyfranco/docker-forgejo-ci/blob/rust/Dockerfile) · [web](https://github.com/studyfranco/docker-forgejo-ci/blob/web/Dockerfile) · [e2e](https://github.com/studyfranco/docker-forgejo-ci/blob/e2e/Dockerfile)

| Job image | Parent | Use |
| --- | --- | --- |
| `ghcr.io/studyfranco/docker-forgejo-ci:stable` | `debian:stable-slim` | Default for the pods |
| `ghcr.io/studyfranco/docker-forgejo-ci:testing` | `debian:testing-slim` | Integration trials |
| `ghcr.io/studyfranco/docker-forgejo-ci:common` | `debian:testing-slim` | Shared job tools without Docker |
| `ghcr.io/studyfranco/docker-forgejo-ci:rust` | `common` | Cargo jobs without Docker |
| `ghcr.io/studyfranco/docker-forgejo-ci:web` | `common` | Playwright Python with Chromium and Firefox |
| `ghcr.io/studyfranco/docker-forgejo-ci:e2e` | `web` | Integrated Rust portal acceptance |

The slim Debian parents avoid inheriting administration tools. Shared dependencies include Bash, Git over HTTPS, CA certificates, tar, gzip, Python 3 and the standalone Node 24 runtime for JavaScript actions such as checkout. SSH submodules require migration to HTTPS. No npm, SSH client, wget or sudo. Only the e2e target installs curl. The Docker channels add jq, Docker CLI 29 and Buildx. They omit Compose and the daemon.

## Release order

1. Publish common, then build rust and web in parallel from the signed common digest.
2. Build e2e from the successful web digest and import /opt/rust from the rust digest.

A common push rebuilds this chain. A rust or web push rebuilds that branch then e2e,
using the published sibling for unchanged inputs. A direct e2e build uses the two published
parent tags. A failure prevents downstream promotion. The stable and testing Docker clients
stay independent. Scripted installs retain required dependencies and omit recommendations
and suggestions. The browser check runs both engines offline.

## Integrated portal runner

The `e2e` branch builds on the published Web image and copies the Rust toolchain from the Rust image and the validation tools for simply_stream_pod.
Use [runner-e2e.yml](examples/runner-e2e.yml) and [e2e-check.yml](.forgejo/workflows/e2e-check.yml).
Use a writable checkout for UID 10001, no Docker socket, no registry credentials.
The Compose standalone binary validates configuration only. curl exercises test host scripts.
Provision Cargo dependencies and RustSec data before the offline checks.
This runner is separate from the trusted image publisher.

## Web runner

Register [runner-web.yml](examples/runner-web.yml) separately from the Docker builder. Make the workspace writable by UID 10001. Keep registry secrets and Docker sockets out of browser jobs. Run [web-check.yml](.forgejo/workflows/web-check.yml) to verify the runner and checkout. The offline probe exercises touch, click, form input and Enter at 390 and 1440 pixels in both browsers. It tests the environment only.

For a repository with its own Playwright Python script, use the bundled virtual environment via `python3` on PATH. The browsers are installed during the image build. No project installation is required for a standalone script using only Playwright and the standard library.

```yaml
jobs:
  portal:
    runs-on: web
    steps:
      - uses: actions/checkout@v6
        with:
          persist-credentials: false
      - run: python3 tests/test_ui_smoke.py
```

See [web-check.py](scripts/web-check.py) for a self-contained example. For a live application, start its server separately and wait for readiness before opening the page. Update the Playwright pin in Dockerfile to refresh both bundled browser versions.

## Rust runner

Register a separate runner using [runner-rust.yml](examples/runner-rust.yml). Keep the daemon socket private to the runner with `docker_host: "-"`. Block network access to daemon APIs and avoid shared host mounts. Give this job no registry secret. Use `runs-on: rust` and try [rust-check.yml](.forgejo/workflows/rust-check.yml) before migrating projects. The job needs a workspace writable by UID 10001. Check volume ownership if checkout fails.

The image includes stable Rust 1.x, Cargo, rustfmt, Clippy, GCC and libc headers. The probe compiles a dependency-free crate offline. Real projects need vendored dependencies or a populated cache for offline builds. Browser tests, cargo-audit, native development libraries beyond libc and STDD scripts require additional provisioning.

## First publication

1. Create an empty Forgejo repository named `docker-forgejo-ci` and push `main` and the six image branches. Configure a push mirror to an empty GitHub repository with the same name. Allow the mirror to update workflow files. Enable GitHub Actions.
2. On GitHub, inspect **Actions → Docker**. An image branch push or manual run builds its exact commit. Monday at 03:37 UTC and manual runs on main rebuild all six branch heads. Pushes to main alone do not publish. The workflow derives the GHCR owner and image name from the actual GitHub repository. Adjust example URLs if its path differs.
3. Docker channels build a scratch image and a child on a disposable hosted VM. Rust runs format, lint and unit tests without a mounted socket. Each channel pushes a unique candidate, signs the digest using Cosign OIDC, then promotes that digest to the channel tag. PRs only build and check tools. They get no package write access and no Docker socket inside the image. Protect main. Signature metadata can become public.
4. Make the GHCR package public for anonymous pulls, or configure read access to GHCR for the runner before it starts a job. Verify the pull from the runner host. The bootstrap does not require the Forgejo registry token.

## Runner setup

Keep the existing global Node runner unchanged. Register a separate runner for the trusted catalogue repository under **Settings → Actions → Runners**. Use an isolated build VM or a disposable build environment with a dedicated Docker daemon, not a production host. Jobs with access to the Docker socket effectively control that daemon and may control its host. Do not run untrusted PRs here. A label alone is not an access boundary.

Merge [the configuration fragment](examples/runner-config.yml) into the new runner's generated configuration. Preserve its registration file and connection settings. Restart the runner daemon and confirm the `docker`, `rust`, `web` or `e2e` label is online. If the runner itself runs in a container, it must already have access to the dedicated daemon's Unix socket at the same path. The automount option only shares a Unix socket. It cannot forward a TCP endpoint into the job. For a remote daemon use a separately secured connection with client authentication and credentials delivered at runtime.

An image update in GHCR does not automatically replace a cached local image. Refresh the tag on the daemon used by the runner before the next job.

```bash
docker pull ghcr.io/studyfranco/docker-forgejo-ci:stable
docker run --rm --network none ghcr.io/studyfranco/docker-forgejo-ci:stable ci-doctor --tools
```

Record a known-good digest. To roll back, use `ghcr.io/studyfranco/docker-forgejo-ci@sha256:…` in the label mapping and restart the runner.

## Verification

Place [runner-check.yml](.forgejo/workflows/runner-check.yml) on the default branch of the repository allowed to use the runner. Run **Actions → Check docker runner → Run workflow**. The probe needs no project checkout or registry password. It checks the client, the server, Buildx, metadata generation and local parent/child builds. It removes its temporary tags on exit.

```yaml
jobs:
  build:
    runs-on: docker
    steps:
      - uses: actions/checkout@v6
        with:
          persist-credentials: false
      - run: ci-doctor --tools
      - run: docker build --pull -t local-test .
```

The catalogue's publishing jobs use the Forgejo secret `REGISTRY_TOKEN` for their target registry. Keep it in the catalogue's Actions settings. Never bake it into this image. The GitHub publisher uses its own automatic GitHub token.

## Local development

```bash
scripts/test
# From main, after git fetch origin. On an image branch, run scripts/build without arguments.
scripts/build common
scripts/build stable
scripts/build testing
scripts/build rust
scripts/build web
scripts/build e2e
```

The first command runs offline contract tests with test doubles. Actual builds need Docker with Buildx and Internet access. The weekly workflow refreshes floating upstream images with `--pull`.

## Troubleshooting

| Symptom | Check |
| --- | --- |
| Job waiting | Runner scope, exact label and capacity |
| Image pull denied | Package visibility, actual GHCR path and runner pull credentials |
| Docker client missing | Effective label mapping and cached image |
| Cannot connect to daemon | Dedicated socket availability and runner configuration |
| Push denied | Registry owner, package permissions and repository secret |

[Forgejo labels](https://forgejo.org/docs/v16.0/admin/actions/configuration/) · [Docker access](https://forgejo.org/docs/v16.0/admin/actions/docker-access/) · [GHCR](https://docs.github.com/en/packages/working-with-a-github-packages-registry/working-with-the-container-registry)

## Last Update
2026-12-21
