# Forgejo CI images

Each image branch contains a standalone Dockerfile. Build with `docker build --pull .`
on that branch. The default branch (`common`) hosts the GitHub Actions workflows and runner examples.

| Branch / GHCR tag | Base | Purpose |
| --- | --- | --- |
| stable, testing | Minimal Debian of the same suite | Docker CLI and Buildx, no daemon |
| podman | docker-baseimages-debian:testing-minimal | Rootless Podman service (`unix:///run/api/podman.sock`) |
| common | docker-baseimages-debian:testing-minimal | Git, Node.js, non-root CI user |
| rust | common | Rust compiler, Cargo, Clippy, rustfmt |
| python | common | Python and pip in a writable virtual environment |
| web | python | Playwright, Chromium, Firefox, FFmpeg |
| e2e | web | Rust, audit, ipset, iptables and integration tools |

Install tools from Debian with mandatory dependencies only. Node.js follows the
suite (currently 20 on stable and 24 on testing). E2E inherits Web and installs
the Rust packages independently. Exceptions are Python Playwright, its patched Firefox and check-jsonschema.
Use `pw.chromium.launch(executable_path="/usr/bin/chromium")` for Debian Chromium.
Use `python3 -m pip install --no-cache-dir -r requirements.txt` as ci. The venv
inherits Debian Python packages. Python is no longer guaranteed in common or rust.
E2E includes the firewall commands without sudo or extra capabilities. For actual
rule changes, use a separate disposable network namespace with NET_ADMIN on a
trusted, isolated runner. Never grant this to ordinary browser jobs.

Each Dockerfile checks its own tools offline. Web exercises clicks and taps on both
browsers. E2E checks the integration tools without mounting a Docker socket.
Dockerfile linting is optional and is outside the runtime image.

GitHub Actions publishes signed images under `ghcr.io/studyfranco/docker-forgejo-ci`.
**Docker** builds `common`, `stable`, `testing` and `podman` in parallel, then `python`.
**Docker second** publishes `rust` and `web` in parallel, and **Docker third** builds `e2e`
after both succeed. Push an image branch, dispatch **Docker**, or let the weekly schedule run
to refresh the set. PRs build the proposed Dockerfile without publishing. Parent tags are resolved
at build time. For reproducible deployments pin the runner image by digest.

## Rootless Podman service

The `podman` branch provides a standalone rootless Podman engine image for future
Forgejo CI runners. It uses `docker-baseimages-debian:testing-minimal` with `podman`,
`uidmap` (keeping Debian's setuid `newuidmap`/`newgidmap`), `slirp4netns`, `fuse-overlayfs`
and `aardvark-dns`, configured with `cgroupfs`, `cgroups="disabled"`,
`default_rootless_network_cmd="slirp4netns"` and subordinate IDs `100000-165535`.

Runtime UID/GID (`PUID`/`PGID`, default `2002:2002`) are injected by Compose via
read-only `/etc/passwd` and `/etc/group` configs with a `tmpfs` `/run/engine`. The
outer Docker service runs `init: true` (so `podman` does not reexec as PID 1) and
`privileged: true` so nested rootless user namespaces (`newuidmap`/`newgidmap` setuid)
and `fuse-overlayfs` work on Linux hosts/CI, while the Podman daemon itself runs as
non-root `PUID:PGID`. See `compose.yml` and `README.md` on the `podman` branch for
deployment steps.

The runner should mount only the `api` directory (`0700`, owned by `PUID:PGID`)
read-only under `/run/engine` and use `DOCKER_HOST=unix:///run/engine/podman.sock`
(with `container.docker_host` set to `"-"` for jobs). Treat socket access as full
control of the nested engine and never share this service with untrusted jobs.

## Docker builds on Forgejo

See the runner examples in `examples/` on `common`. Keep Docker access isolated from
untrusted jobs. The Rust, Web and E2E profiles need no Docker socket.

Use the dedicated `testing` runner label and the `:testing` job image in
`examples/runner-config.yml`. The branch named `testing` provides Docker CLI
and Buildx. The runner must supply a separate isolated Docker daemon.
Restrict this runner to trusted workflows. Never give it production Docker access.
For rollback change both the runner mapping and any job-level image override to
`:stable`.

### Dedicated testing runner

The optional [Compose example](examples/compose-testing.yml) pairs one runner with
one Docker-in-Docker daemon on a dedicated build VM. The two containers share
a named volume for the Unix socket. No host Docker socket or TCP port is exposed.
Only DinD needs privileged mode. The runner needs group 0 to access the DinD
socket. Jobs control the full inner daemon, including its cache and sibling
containers. This is isolation from the normal host socket, not a security
boundary for untrusted code. Never share this engine with other runners.

From `examples/`, use a separate writable `testing-data/` directory containing
the registration for this dedicated runner. Never reuse a running runner's
identity. Register the label `testing` for trusted repositories only. Verify
the image URL and permissions for UID 1001 before starting.

    docker compose -f compose-testing.yml config --quiet
    docker compose -f compose-testing.yml up -d
    docker compose -f compose-testing.yml exec engine docker --host=unix:///run/testing-docker/docker.sock info

### Existing TCP DinD

Use [the TCP fragment](examples/runner-testing-tcp.yml) instead of the Unix
example when the runner already uses a dedicated TCP Docker-in-Docker service.
No new daemon is needed. Confirm the daemon belongs to a trusted testing runner
only. A global runner must not pass Docker access to unrelated workflows.

1. Preserve the runner's working TCP endpoint in `container.docker_host`.
   The service name in the example is illustrative. If the running runner obtains
   that address from its own DOCKER_HOST, use that existing address.
2. Merge `runner.envs.DOCKER_HOST` and append the `--add-host` flag to the
   existing `container.options`. Nested jobs use the inner Docker host gateway.
   Use the daemon's internal listening port. The outer Compose service name
   need not resolve inside a nested job.
3. Restart only the dedicated runner and verify a server version and scratch build.

The example assumes an existing plaintext service on a private, isolated network
with no untrusted peers. Anyone reaching it controls DinD. Do not expose port
2375 to the host or LAN. If TLS is enabled, preserve TLS verification, matching
server names and client certificates. Do not switch a TLS service to plaintext.

## Temporary Debian test environments

The `testing` image includes `ci-test-image` for ephemeral Debian package builds
on a trusted, isolated, persistent Docker daemon:

```yaml
- name: Test with Debian NumPy
  run: |
    image=$(ci-test-image python python3-numpy)
    docker run --rm -i "$image" python3 - < tests/check_numpy.py
```

It pulls the base to resolve its digest, builds only when no matching image under
15 days old exists, accepts `common`, `python`, `rust`, `web` or `e2e` and unversioned
package names, and runs the resulting container as `ci`. Preview expired images with
`ci-test-image --cleanup --dry-run`.

## Last Update
2026-12-23
