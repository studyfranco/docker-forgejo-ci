# Docker CI for Forgejo

<div align="center">

[![Docker](https://github.com/studyfranco/docker-forgejo-ci/actions/workflows/docker-publish.yml/badge.svg)](https://github.com/studyfranco/docker-forgejo-ci/actions/workflows/docker-publish.yml)
[![Last commit](https://img.shields.io/github/last-commit/studyfranco/docker-forgejo-ci)](https://github.com/studyfranco/docker-forgejo-ci/commits/main)

</div>

A Debian job image for trusted Forgejo Actions builds on Linux amd64. GitHub Actions builds and signs it on hosted VMs. Forgejo Runner pulls it when a job requests the `docker` label. The runner service and Docker daemon remain separate.

[Images](#images) · [First publication](#first-publication) · [Runner setup](#runner-setup) · [Verification](#verification) · [Troubleshooting](#troubleshooting)

## Images

| Job image | Parent | Use |
| --- | --- | --- |
| `ghcr.io/studyfranco/docker-forgejo-ci:stable` | `docker-baseimages-debian:stable` | Default for the pods |
| `ghcr.io/studyfranco/docker-forgejo-ci:testing` | `docker-baseimages-debian:testing` | Integration trials |

Both channels use one Dockerfile and the [Debian base images](https://github.com/studyfranco/docker-baseimages-debian). Included tools are Node.js 24 for JavaScript actions, Docker CLI 29, Buildx, Compose, Git, SSH client, Bash, Python 3, jq, curl, tar and compression utilities. The image does not include dockerd, Rust or Chromium.

## First publication

1. Create an empty Forgejo repository named `docker-forgejo-ci` and push `main`. Configure a push mirror to an empty GitHub repository with the same name. Allow the mirror to update workflow files. Enable GitHub Actions.
2. On GitHub, inspect **Actions → Docker**. Pushes to main, Monday at 03:37 UTC and manual runs on main build both channels. The workflow derives the GHCR owner and image name from the actual GitHub repository. Adjust example URLs if its path differs.
3. For each channel, the workflow tests the tools, builds a scratch image and a child on a disposable hosted VM, pushes a unique candidate, signs the digest using Cosign OIDC, then promotes that digest to the channel tag. PRs only build and check tools. They get no package write access and no Docker socket inside the image. Protect main. Signature metadata can become public.
4. Make the GHCR package public for anonymous pulls, or configure read access to GHCR for the runner before it starts a job. Verify the pull from the runner host. The bootstrap does not require the Forgejo registry token.

## Runner setup

Keep the existing global Node runner unchanged. Register a separate runner for the trusted catalogue repository under **Settings → Actions → Runners**. Use an isolated build VM or a disposable build environment with a dedicated Docker daemon, not a production host. Jobs with access to the Docker socket effectively control that daemon and may control its host. Do not run untrusted PRs here. A label alone is not an access boundary.

Merge [the configuration fragment](examples/runner-config.yml) into the new runner's generated configuration. Preserve its registration file and connection settings. Restart the runner daemon and confirm the `docker` label is online. If the runner itself runs in a container, it must already have access to the dedicated daemon's Unix socket at the same path. The automount option only shares a Unix socket. It cannot forward a TCP endpoint into the job. For a remote daemon use a separately secured connection with client authentication and credentials delivered at runtime.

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
scripts/build stable
scripts/build testing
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
