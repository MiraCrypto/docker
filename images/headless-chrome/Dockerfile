FROM docker.io/library/debian:trixie-slim

ARG DEBIAN_FRONTEND=noninteractive

RUN apt-get update \
    && apt-get upgrade -y \
    && apt-get install -y --no-install-recommends \
        ca-certificates \
        chromium \
        fonts-liberation \
        fonts-noto-cjk \
        fonts-noto-color-emoji \
        fonts-noto-core \
    && rm -rf /var/lib/apt/lists/* \
    && groupadd --gid 1000 --system chrome \
    && useradd --uid 1000 --gid 1000 --system --home-dir /profile --shell /usr/sbin/nologin chrome \
    && mkdir -p /profile /devtools-endpoint \
    && chmod 1777 /profile /devtools-endpoint

COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod 0755 /usr/local/bin/entrypoint.sh

ENV HOME=/profile \
    XDG_CONFIG_HOME=/profile \
    XDG_CACHE_HOME=/profile

USER 1000:1000
WORKDIR /profile
EXPOSE 9222
STOPSIGNAL SIGTERM

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
