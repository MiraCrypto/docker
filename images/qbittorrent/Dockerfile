FROM docker.io/library/debian:trixie-slim

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update \
    && apt-get upgrade -y --no-install-recommends \
    && apt-get install -y --no-install-recommends \
        ca-certificates \
        qbittorrent-nox \
        tzdata \
    && rm -rf /var/lib/apt/lists/* \
    && groupadd --gid 1000 --system qbittorrent \
    && useradd --uid 1000 --gid 1000 --system --home-dir /config --shell /usr/sbin/nologin qbittorrent \
    && mkdir -p /config /downloads \
    && chown 1000:1000 /config /downloads

ENV HOME=/config \
    XDG_CONFIG_HOME=/config \
    XDG_DATA_HOME=/config

USER 1000:1000
WORKDIR /config
EXPOSE 8080 6881 6881/udp
STOPSIGNAL SIGTERM

ENTRYPOINT ["/usr/bin/qbittorrent-nox"]
