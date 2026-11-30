# docker

Generic, always-refreshed multi-arch container images built with Docker Buildx Bake and published to GHCR on a weekly schedule so OS and branch-scoped security patches stay current while respecting vendor defaults.

## Versioning Policy

- **No floating `latest` tags or unpinned major versions:** Every target pins its distro suite (`trixie`) and compatibility branch (`5.1`, `8.4`, `7.4`, `7.1`, `5.2`).
- **Pull branch tags, not patch tags:** CI also publishes the resolved patch version as an informational tag (for example `7.1.5-php8.4-trixie` or `8.4.28-apache-trixie`) and `org.opencontainers.image.version` label so published versions are visible in GHCR. Downstream deployments should pull the branch tags (`7.1-php8.4-trixie`, `8.4-apache-trixie`, `5.1-trixie`) rather than pinning patch tags so weekly security refreshes apply automatically.
- **Explicit branch upgrades via Git:** Advancing to a new major/feature branch (for example `php` `8.4` → `8.5` or `wordpress` `7.1` → `7.2`) is always an explicit commit in `docker-bake.hcl`.

## Targets

| Target | Image | Base | Tags | Platforms | Summary |
| --- | --- | --- | --- | --- | --- |
| `qbittorrent-5-1` | `qbittorrent` | `debian:trixie-slim` | `5.1-trixie`, `trixie` | `linux/amd64`, `linux/arm64` | Minimal headless `qbittorrent-nox` (`5.1.x` + `libtorrent 2.0.x`) |
| `php-8-4` | `php` | `debian:trixie-slim` | `8.4-apache-trixie`, `8.4-trixie`, `8.4` | `linux/amd64`, `linux/arm64` | Apache + Debian Trixie native PHP `8.4` |
| `php-7-4` | `php` | `debian:trixie-slim` | `7.4-apache-trixie`, `7.4-trixie`, `7.4` | `linux/amd64`, `linux/arm64` | Apache + Sury PHP `7.4` on Debian Trixie |
| `wordpress-7-1` | `wordpress` | `target:php-8-4` | `7.1-php8.4-trixie` | `linux/amd64`, `linux/arm64` | Checksum-verified WordPress `7.1.x` on PHP `8.4` |
| `wordpress-5-2` | `wordpress` | `target:php-7-4` | `5.2-php7.4-trixie` | `linux/amd64`, `linux/arm64` | Checksum-verified WordPress `5.2.x` on PHP `7.4` |
| `headless-chrome-trixie` | `headless-chrome` | `debian:trixie-slim` | `trixie` | `linux/amd64`, `linux/arm64` | Headless Chromium (`--headless=new`) with DevTools endpoint discovery and Noto fonts |

Images publish to `ghcr.io/<owner>/<repo>/<image>` (`REGISTRY` and `REPO` variables in `docker-bake.hcl`).

## Repository Layout

```text
docker/
├── AGENTS.md                     # Repository design and maintenance invariants
├── docker-bake.hcl               # Single source of truth for targets, tags, dependencies, and build args
├── .github/workflows/build.yml   # Hadolint, ShellCheck, Bake smoke tests, and multi-arch GHCR publish
└── images/
    ├── headless-chrome/
    │   ├── Dockerfile
    │   ├── README.md
    │   ├── entrypoint.sh
    │   └── test.sh
    ├── php/
    │   ├── Dockerfile.7.4
    │   ├── Dockerfile.8.4
    │   ├── README.md
    │   ├── apache-php.conf
    │   ├── apache2-foreground
    │   ├── php.ini
    │   └── test.sh
    ├── qbittorrent/
    │   ├── Dockerfile
    │   ├── README.md
    │   └── test.sh
    └── wordpress/
        ├── Dockerfile
        ├── README.md
        ├── resolve-wp-version.php
        ├── test.sh
        └── verify-wp-checksums.php
```

## Local Build & Test

```bash
# Build all native targets via Docker Buildx Bake
docker buildx bake --pull --load --set '*.platform=linux/amd64'

# Run smoke tests
images/qbittorrent/test.sh ghcr.io/local/docker/qbittorrent:5.1-trixie
images/php/test.sh ghcr.io/local/docker/php:8.4-apache-trixie
images/php/test.sh ghcr.io/local/docker/php:7.4-apache-trixie
images/wordpress/test.sh ghcr.io/local/docker/wordpress:7.1-php8.4-trixie
images/wordpress/test.sh ghcr.io/local/docker/wordpress:5.2-php7.4-trixie
images/headless-chrome/test.sh ghcr.io/local/docker/headless-chrome:trixie
```
