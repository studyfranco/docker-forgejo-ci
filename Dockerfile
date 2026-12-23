FROM ghcr.io/studyfranco/docker-baseimages-debian:testing-minimal

ARG DEBIAN_FRONTEND=noninteractive

RUN set -eux \
    && apt-get update \
    && apt-get install -y --no-install-recommends podman uidmap passt fuse-overlayfs aardvark-dns \
    && apt-get clean \
    && rm -rf /var/cache/apt/* /var/lib/apt/lists/* /var/log/apt/* \
    && groupadd --gid 2002 podman \
    && useradd --create-home --uid 2002 --gid 2002 podman \
    && grep -q '^podman:' /etc/subuid \
    && grep -q '^podman:' /etc/subgid \
    && install -d -m 700 -o podman -g podman /run/engine /run/api /home/podman/.local/share/containers \
    && mkdir -p /etc/containers \
    && printf '[engine]\ncgroup_manager="cgroupfs"\nevents_logger="file"\n[containers]\ncgroups="disabled"\n' > /etc/containers/containers.conf \
    && printf '[storage]\ndriver="overlay"\n[storage.options.overlay]\nmount_program="/usr/bin/fuse-overlayfs"\n' > /etc/containers/storage.conf

ENV HOME=/home/podman XDG_RUNTIME_DIR=/run/engine
USER podman
RUN --network=none test "$(id -u)" = 2002 && podman --version && command -v pasta newuidmap newgidmap fuse-overlayfs
CMD ["podman", "system", "service", "--time=0", "unix:///run/api/podman.sock"]
