# qbittorrent

Minimal headless `qbittorrent-nox` on `debian:trixie-slim`, dynamically linked against Debian Trixie's `qbittorrent-nox` (`5.1.x`) and `libtorrent-rasterbar` (`2.0.x`).

## Runtime Behavior

- **Direct PID 1 execution:** Runs `/usr/bin/qbittorrent-nox` (`STOPSIGNAL SIGTERM`) with no wrapper so shutdown flushes `.fastresume` cleanly. Set a generous `TimeoutStopSec` (e.g. `1800`) on large seedboxes.
- **Non-root default:** Runs as UID/GID `1000:1000`; override via `--user <uid>:<gid>` to match host volume ownership.
- **Vendor defaults preserved:** Does not bake `QBT_WEBUI_PORT`, `QBT_TORRENTING_PORT`, or `QBT_CONFIRM_LEGAL_NOTICE` into the image so existing `qBittorrent.conf` settings are never overridden. Pass `-e QBT_CONFIRM_LEGAL_NOTICE=1` when bootstrapping a fresh `/config` directory.
- **Config layout:** Sets `HOME=/config`, `XDG_CONFIG_HOME=/config`, and `XDG_DATA_HOME=/config` so state lives under `/config/qBittorrent/`.

## Example

```bash
podman run --rm \
  --user 1000:1000 \
  --network=host \
  -e TZ=UTC \
  -e QBT_CONFIRM_LEGAL_NOTICE=1 \
  -v /data/qbittorrent/config:/config \
  -v /data/downloads:/downloads \
  ghcr.io/<owner>/docker/qbittorrent:5.1-trixie
```
