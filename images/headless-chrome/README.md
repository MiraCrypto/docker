# headless-chrome

Headless Debian Trixie `chromium` (`--headless=new`) exposing Chrome DevTools on port `9222`, bundled with Liberation and Noto (core, CJK, and color emoji) fonts.

## Runtime Behavior

- **DevTools endpoint discovery:** Publishes `/devtools-endpoint/DevToolsActivePort` derived from Chromium's startup log line so DevTools clients can connect to a running headless browser.
- **Non-root default:** Runs as UID/GID `1000:1000` with sticky-writable `/profile` and `/devtools-endpoint` directories; override via `--user <uid>:<gid>` to match host bind-mount ownership.
- **Extra Chromium flags:** Any command arguments passed to the container are forwarded to `chromium` (for example `--window-size=1920,1080`). Chromium binds DevTools to loopback (`127.0.0.1:9222`), so run with `--network=host` when connecting from host clients.
- **Fontconfig layering:** Preserves Debian fontconfig defaults; mount custom font rules read-only under `/etc/fonts/conf.d/` when needed.
- **Signal handling:** Forwards `SIGTERM` and `SIGINT` to Chromium for clean shutdown.

## Example

```bash
docker run --rm --init \
  --user "$(id -u):$(id -g)" \
  --network=host \
  -v "$HOME/.config/google-chrome:/devtools-endpoint" \
  ghcr.io/<owner>/docker/headless-chrome:trixie
```
