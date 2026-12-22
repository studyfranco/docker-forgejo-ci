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
the Rust packages independently. Exceptions are Python Playwright, its patched Firefox and check-jsonschema.
Use `pw.chromium.launch(executable_path="/usr/bin/chromium")` for Debian Chromium.
Each Dockerfile checks its own tools offline. Web exercises clicks and taps on both
browsers. E2E checks the integration tools without mounting a Docker socket.
Dockerfile linting is optional and is outside the runtime image.

GitHub Actions publishes signed images under `ghcr.io/studyfranco/docker-forgejo-ci`.
Docker builds the three bases. Docker second publishes Rust and Web in parallel,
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
