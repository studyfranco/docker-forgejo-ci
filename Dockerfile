FROM ghcr.io/studyfranco/docker-baseimages-debian:testing-minimal

ARG DEBIAN_FRONTEND=noninteractive

RUN set -eux \
    && apt-get update \
    && apt-get install -y --no-install-recommends podman uidmap libcap2-bin passt fuse-overlayfs aardvark-dns \
    && chmod u-s /usr/bin/newuidmap /usr/bin/newgidmap \
    && setcap cap_setuid=ep /usr/bin/newuidmap \
    && setcap cap_setgid=ep /usr/bin/newgidmap \
    && apt-get clean \
    && rm -rf /var/cache/apt/* /var/lib/apt/lists/* /var/log/apt/* \
    && echo 'podman:100000:65536' > /etc/subuid \
    && cp /etc/subuid /etc/subgid \
    && mkdir -p /etc/containers \
    && printf '[engine]\ncgroup_manager="cgroupfs"\nevents_logger="file"\n[containers]\ncgroups="disabled"\n' > /etc/containers/containers.conf \
    && printf '[storage]\ndriver="overlay"\n[storage.options.overlay]\nmount_program="/usr/bin/fuse-overlayfs"\n' > /etc/containers/storage.conf

RUN --network=none podman --version && command -v pasta newuidmap newgidmap fuse-overlayfs
ENV HOME=/home/podman USER=podman XDG_RUNTIME_DIR=/run/engine
USER nobody
CMD ["podman", "system", "service", "--time=0", "unix:///run/api/podman.sock"]
