# wordpress

Official checksum-verified WordPress core layered directly onto `images/php` via Docker Buildx Bake (`FROM php-base`).

## Build Arguments

| Arg | Default | Purpose |
| --- | --- | --- |
| `WP_BRANCH` | `7.1` | Pinned WordPress `X.Y` release branch (`7.1`, `5.2`); resolves the latest security/maintenance patch via `api.wordpress.org/core/version-check/1.7/` and verifies every core file via `api.wordpress.org/core/checksums/1.0/` |

## Runtime Behavior

- Preserves the unmodified official WordPress core and `wp-content/` tree (core owned `root:root`, `wp-content/` owned `www-data:www-data`).
- Works out of the box for standard WordPress setup, or with read-only bind-mounts for `wp-config.php`, `.htaccess`, and `wp-content/` in immutable deployments.

## Example

```bash
podman run --rm \
  --security-opt=no-new-privileges \
  --cap-drop=ALL \
  --cap-add=SETGID,SETUID,NET_BIND_SERVICE \
  -v /srv/site/wp-config.php:/var/www/html/wp-config.php:ro \
  -v /srv/site/.htaccess:/var/www/html/.htaccess:ro \
  -v /srv/site/wp-content:/var/www/html/wp-content:ro \
  -v /srv/site/wp-content/uploads:/var/www/html/wp-content/uploads:rw \
  -p 127.0.0.1:8080:80 \
  ghcr.io/<owner>/docker/wordpress:7.1-php8.4-trixie
```
