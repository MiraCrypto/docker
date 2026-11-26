#!/usr/bin/env bash
set -euo pipefail

IMAGE="${1:?Usage: test.sh <image>}"
CONTAINER_NAME="test-qbt-$$"
TMP_CONFIG="$(mktemp -d)"

cleanup() {
    docker rm -f "$CONTAINER_NAME" >/dev/null 2>&1 || true
    rm -rf "$TMP_CONFIG"
}
trap cleanup EXIT

VERSION_OUTPUT="$(docker run --rm "$IMAGE" --version)"
echo "Version: $VERSION_OUTPUT"
grep -qE '^qBittorrent v[0-9]+\.' <<<"$VERSION_OUTPUT"
RESOLVED_VERSION="$(awk '{sub(/^v/, "", $2); print $2}' <<<"$VERSION_OUTPUT")"
echo "IMAGE_VERSION=${RESOLVED_VERSION}"

UID_OUTPUT="$(docker run --rm --entrypoint id "$IMAGE" -u)"
if [[ "$UID_OUTPUT" == "0" ]]; then
    echo "Expected non-root default UID, got 0" >&2
    exit 1
fi

docker run -d \
    --name "$CONTAINER_NAME" \
    --user "$(id -u):$(id -g)" \
    -e QBT_CONFIRM_LEGAL_NOTICE=1 \
    -p 127.0.0.1:0:8080 \
    -v "$TMP_CONFIG:/config" \
    "$IMAGE" >/dev/null

PORT="$(docker port "$CONTAINER_NAME" 8080/tcp | head -n 1 | awk -F: '{print $NF}')"
if [[ -z "$PORT" ]]; then
    echo "Failed to resolve mapped WebUI port" >&2
    exit 1
fi

READY=0
for _ in $(seq 1 30); do
    if curl -fsS -m 2 -H "Host: localhost:8080" "http://127.0.0.1:${PORT}/" >/dev/null 2>&1; then
        READY=1
        break
    fi
    sleep 0.5
done

if [[ "$READY" -ne 1 ]]; then
    echo "qBittorrent WebUI did not become ready on port ${PORT}" >&2
    docker logs "$CONTAINER_NAME" >&2 || true
    exit 1
fi

HTML="$(curl -fsS -m 2 -H "Host: localhost:8080" "http://127.0.0.1:${PORT}/")"
if ! grep -qi "qBittorrent" <<<"$HTML"; then
    echo "Expected qBittorrent WebUI page on /" >&2
    exit 1
fi

if [[ ! -d "$TMP_CONFIG/qBittorrent/BT_backup" ]]; then
    echo "Expected XDG state directory at /config/qBittorrent/BT_backup" >&2
    ls -la "$TMP_CONFIG" >&2
    exit 1
fi

docker stop -t 15 "$CONTAINER_NAME" >/dev/null
EXIT_CODE="$(docker inspect -f '{{.State.ExitCode}}' "$CONTAINER_NAME")"
if [[ "$EXIT_CODE" != "0" ]]; then
    echo "Expected clean SIGTERM exit 0, got ${EXIT_CODE}" >&2
    docker logs "$CONTAINER_NAME" >&2 || true
    exit 1
fi

echo "qbittorrent smoke test passed."
