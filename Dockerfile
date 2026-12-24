FROM ghcr.io/studyfranco/docker-baseimages-debian:testing-minimal

ARG DEBIAN_FRONTEND=noninteractive

RUN set -eux \
    && apt-get update \
    && apt-get install -y --no-install-recommends podman uidmap slirp4netns fuse-overlayfs aardvark-dns nftables \
    && apt-get clean \
    && rm -rf /var/cache/apt/* /var/lib/apt/lists/* /var/log/apt/* \
    && echo 'podman:100000:65536' > /etc/subuid \
    && cp /etc/subuid /etc/subgid \
    && mkdir -p /etc/containers \
    && printf '[engine]\ncgroup_manager="cgroupfs"\nevents_logger="file"\n[containers]\ncgroups="disabled"\ndns_servers=["10.0.2.3"]\n[network]\ndefault_rootless_network_cmd="slirp4netns"\n' > /etc/containers/containers.conf \
    && printf '[storage]\ndriver="overlay"\n[storage.options.overlay]\nmount_program="/usr/bin/fuse-overlayfs"\n' > /etc/containers/storage.conf

RUN --network=none podman --version && command -v slirp4netns newuidmap newgidmap fuse-overlayfs && test -x /usr/sbin/nft && test -u /usr/bin/newuidmap && test -u /usr/bin/newgidmap
ENV HOME=/home/podman USER=podman XDG_RUNTIME_DIR=/run/engine
USER nobody
CMD ["sh", "-c", "(until [ -S /run/api/podman.sock ]; do sleep 0.2; done; chmod 660 /run/api/podman.sock) & exec podman system service --time=0 unix:///run/api/podman.sock"]
