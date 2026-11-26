# Repository Guidelines

## Scope & Neutrality
- Maintain this repository as a generic, unbranded collection of always-refreshed container images published to GHCR.
- Keep Dockerfiles, runtime configs, helper scripts, documentation, and commit messages strictly agnostic of downstream hosts, domains, inventories, or secrets.

## Vendor Defaults First
- Preserve upstream OS and application vendor defaults unless a change is strictly required for container execution (foreground process, stdout/stderr logging, non-root runtime, or clean signal handling).
- Never bake site-specific tuning (custom PHP memory/upload limits, host Unix sockets, reverse-proxy CIDR trusts, deleted upstream app files, or runtime port env overrides) into generic images; let operators layer those via mounted configs or runtime flags.

## Versioning & Refresh Invariants
- Never publish floating `latest` tags or resolve unpinned major/feature versions at build time.
- Pin each target to a compatibility boundary where upstream guarantees safe security and maintenance refreshes (such as a distro suite or `X.Y` release branch). Weekly `--pull --no-cache` rebuilds absorb OS and branch-scoped CVE patches automatically; advancing across major or breaking boundaries always requires an explicit Git commit in `docker-bake.hcl`.
- Surface resolved patch versions via `IMAGE_VERSION=<ver>` in `test.sh` for informational GHCR tags and `org.opencontainers.image.version` labels, while continuing to recommend branch tags for deployment.

## Image Design & Track Separation
- Factor shared runtimes into standalone base targets chained natively via Buildx Bake `contexts = { ... = "target:<base>" }` rather than duplicating runtime setup or custom CI scripts.
- Maintain diverging runtime tracks as separate, linear `Dockerfile.<track>` files sharing common config assets whenever package repositories or dependencies differ—avoid branching conditionals inside Dockerfiles. Share a single `Dockerfile` only when build mechanics are genuinely uniform across variants.
- Verify externally fetched upstream archives against official checksums or signatures during build and remove temporary build helpers before completing the layer.

## Manifest, CI & Verification
- Treat `docker-bake.hcl` as the single source of truth for targets, contexts, Dockerfiles, dependencies, platforms, pinned tags, and build args—so local `docker buildx bake` and `.github/workflows/build.yml` execute the exact same graph.
- Pair every image under `images/<name>/` with an executable `test.sh <image>` smoke test using ephemeral ports and cleanup traps to verify real runtime behavior locally and gate GHCR publishes.
