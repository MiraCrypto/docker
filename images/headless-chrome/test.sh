#!/usr/bin/env bash
set -euo pipefail

IMAGE="${1:?Usage: test.sh <image>}"
CONTAINER_NAME="test-headless-chrome-$$"
TMP_ENDPOINT="$(mktemp -d)"

cleanup() {
    docker rm -f "$CONTAINER_NAME" >/dev/null 2>&1 || true
    rm -rf "$TMP_ENDPOINT"
}
trap cleanup EXIT

VERSION_OUTPUT="$(docker run --rm --entrypoint chromium "$IMAGE" --version)"
echo "Version: $VERSION_OUTPUT"
grep -qE '^Chromium [0-9]+\.' <<<"$VERSION_OUTPUT"
RESOLVED_VERSION="$(awk '{print $2}' <<<"$VERSION_OUTPUT")"
echo "IMAGE_VERSION=${RESOLVED_VERSION}"

UID_OUTPUT="$(docker run --rm --entrypoint id "$IMAGE" -u)"
if [[ "$UID_OUTPUT" == "0" ]]; then
    echo "Expected non-root default UID, got 0" >&2
    exit 1
fi

docker run -d \
    --init \
    --name "$CONTAINER_NAME" \
    --user "$(id -u):$(id -g)" \
    -v "$TMP_ENDPOINT:/devtools-endpoint" \
    "$IMAGE" >/dev/null

query_devtools_version() {
    timeout 3 docker exec -i "$CONTAINER_NAME" bash <<'EOF' 2>/dev/null
exec 3<>/dev/tcp/127.0.0.1/9222
printf 'GET /json/version HTTP/1.1\r\nHost: localhost:9222\r\nConnection: close\r\n\r\n' >&3
while IFS= read -r -t 2 line <&3; do
    printf '%s\n' "$line"
    [[ "$line" == *"}"* ]] && break
done
EOF
}

READY=0
VERSION_JSON=""
for _ in $(seq 1 40); do
    if [[ -s "$TMP_ENDPOINT/DevToolsActivePort" ]] && VERSION_JSON="$(query_devtools_version)"; then
        if grep -q '"Browser"' <<<"$VERSION_JSON"; then
            READY=1
            break
        fi
    fi
    sleep 0.5
done

if [[ "$READY" -ne 1 ]]; then
    echo "Headless Chromium DevTools did not become ready on 127.0.0.1:9222" >&2
    docker logs "$CONTAINER_NAME" >&2 || true
    exit 1
fi

ACTIVE_PORT_CONTENT="$(cat "$TMP_ENDPOINT/DevToolsActivePort")"
if ! grep -q '^9222$' <<<"$ACTIVE_PORT_CONTENT" || ! grep -q '^/devtools/browser/' <<<"$ACTIVE_PORT_CONTENT"; then
    echo "Unexpected DevToolsActivePort contents:" >&2
    echo "$ACTIVE_PORT_CONTENT" >&2
    exit 1
fi

ACTIVE_PATH="$(tail -n 1 <<<"$ACTIVE_PORT_CONTENT")"
if ! grep -Fq "$ACTIVE_PATH" <<<"$VERSION_JSON"; then
    echo "Expected DevToolsActivePort path ${ACTIVE_PATH} in /json/version response:" >&2
    echo "$VERSION_JSON" >&2
    exit 1
fi

docker stop -t 15 "$CONTAINER_NAME" >/dev/null
EXIT_CODE="$(docker inspect -f '{{.State.ExitCode}}' "$CONTAINER_NAME")"
if [[ "$EXIT_CODE" != "0" ]]; then
    echo "Expected clean SIGTERM exit 0, got ${EXIT_CODE}" >&2
    docker logs "$CONTAINER_NAME" >&2 || true
    exit 1
fi

echo "headless-chrome smoke test passed."
