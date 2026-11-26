# php

Apache (`mod_php`) + PHP runtime images on `debian:trixie-slim`, preserving Debian vendor defaults with container stdout/stderr logging and minimal Apache config (`ServerName localhost`, `ServerTokens Prod`, `AllowOverride All`).

## Tracks

| Track | Dockerfile | Source | Tags |
| --- | --- | --- | --- |
| PHP `8.4` | `Dockerfile.8.4` | Debian Trixie native (`trixie` / `trixie-security`) | `8.4-apache-trixie`, `8.4-trixie`, `8.4` |
| PHP `7.4` | `Dockerfile.7.4` | Sury (`packages.sury.org/php` on `trixie`) | `7.4-apache-trixie`, `7.4-trixie`, `7.4` |

## Runtime Details

- Extensions: `bcmath`, `curl`, `gd`, `imagick`, `intl`, `mbstring`, `mysql`, `opcache`, `readline`, `sodium`, `sqlite3`, `xml`, `zip` (plus `json` on PHP `7.4`).
- `php.ini` sets only `error_log = /dev/stderr` and `expose_php = Off`; all memory, upload, OPcache, and database defaults follow Debian's stock PHP configuration and can be customized by mounting a `.ini` under `/etc/php/<ver>/apache2/conf.d/`.
- Apache logs to `/dev/stdout` and `/dev/stderr`, enables `rewrite`, `expires`, and `headers`, and uses `STOPSIGNAL SIGWINCH`.

## Example

```bash
podman run --rm \
  --security-opt=no-new-privileges \
  --cap-drop=ALL \
  --cap-add=SETGID,SETUID,NET_BIND_SERVICE \
  -v /srv/app:/var/www/html:ro \
  -p 127.0.0.1:8080:80 \
  ghcr.io/<owner>/docker/php:8.4-apache-trixie
```
