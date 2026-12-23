# Forgejo CI images

Each image branch contains a standalone Dockerfile. Build with `docker build --pull .`
on that branch. The default branch hosts the workflows and runner examples.

| Branch / GHCR tag | Base | Purpose |
| --- | --- | --- |
| stable, testing | Minimal Debian of the same suite | Docker CLI and Buildx, no daemon |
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
Docker builds the three bases and then Python. Docker second publishes Rust and Web in parallel,
and Docker third builds E2E after both succeed. Push an image branch or manually start Docker on common to refresh the set.
PRs build the proposed Dockerfile without publishing. Parent tags are resolved
at build time. For reproducible deployments pin the runner image by digest.

See the runner examples on common. Keep Docker access isolated from untrusted jobs.
The Rust, Web and E2E profiles need no Docker socket. Browser checks run offline
during the build. Run project-specific integration tests in the consuming repository.

## Docker builds on Forgejo

Use the dedicated `testing` runner label and the `:testing` job image in
`examples/runner-config.yml`. The branch named `testing` provides Docker CLI
and Buildx. The runner must supply a separate isolated Docker daemon.
Restrict this runner to trusted workflows. Never give it production Docker access.
Run **Check docker runner** on common to test a local scratch build without publishing.
For rollback change both the runner mapping and any job-level image override to
`:stable`. GitHub publication of these runner images remains on ubuntu-latest.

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

Run **Check docker runner** on common. The job must reach the inner daemon
and build a scratch image. If an isolated Unix daemon already exists, share its
socket directory at the same path on the daemon and runner and adjust
`container.docker_host` to match. A socket bound from the host's normal Docker
daemon does not provide isolation. For existing TCP DinD see the
[Forgejo Docker access guide](https://forgejo.org/docs/latest/admin/actions/docker-access/).
Do not pass the testing socket to the global, Rust, Web or E2E runners.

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
3. Restart only the dedicated runner and dispatch **Check docker runner** on
   common. Require both a server version and a successful scratch image build.

The example assumes an existing plaintext service on a private, isolated network
with no untrusted peers. Anyone reaching it controls DinD. Do not expose port
2375 to the host or LAN. If TLS is enabled, preserve TLS verification, matching
server names and client certificates. Do not switch a TLS service to plaintext.

## Temporary Debian test environments on Forgejo

Use the trusted `testing` runner with an isolated, persistent Docker daemon.
The job container includes `ci-test-image`. No sudo, registry credentials or
additional packages are needed in the project image. For example, after checkout:

```yaml
- name: Test with Debian NumPy
  run: |
    image=$(ci-test-image python python3-numpy)
    docker run --rm -i "$image" python3 - < tests/check_numpy.py
```

The helper pulls the base to resolve its digest. It builds only when the exact
base and normalized package list have no matching image under 15 days old.
It accepts common, python, rust, web or e2e and unversioned package names.
APT runs at build time. The resulting container runs as ci. The example streams
one script over stdin because the job's workspace path may not exist on DinD.
Nothing is pushed. Do not share the daemon with untrusted builds.

The daily Forgejo workflow on common runs at 02:37 UTC. Its first step removes expired
local tags named stdd-test with the helper's label, skips images referenced by
containers and never forces removal. The TTL is measured from creation, not use.
Preview with `ci-test-image --cleanup --dry-run`. Each daemon needs its own
scheduled run if several runners share this label. Registry versions and
BuildKit cache are separate. Check disk use with `docker system df`.

The second step removes dangling images bearing this repository's OCI source
label, regardless of age. When a new pull replaces :web, the previous image
becomes eligible if no tag or container still references it. A remote update
alone does not change the local tag. There is no global prune or registry
deletion. Preview candidates on the isolated daemon with:

```sh
docker image ls --filter dangling=true --filter 'label=org.opencontainers.image.source=https://github.com/studyfranco/docker-forgejo-ci'
```

**Check runner capabilities** is a manual, checkout-free probe. It checks the
testing job's CLI, daemon, default builder and helper. The local image flags
image_1 to image_5 refer to common, python, rust, web and e2e in that order.
An unknown result means the daemon was unreachable. A cache miss is not a
registry failure. The probe does not install, build or delete anything.
