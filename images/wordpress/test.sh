#!/usr/bin/env bash
set -euo pipefail

IMAGE="${1:?Usage: test.sh <image>}"
CONTAINER_NAME="test-wp-$$"

cleanup() {
    docker rm -f "$CONTAINER_NAME" >/dev/null 2>&1 || true
}
trap cleanup EXIT

docker run --rm "$IMAGE" apache2ctl -t

WP_VER="$(docker run --rm "$IMAGE" php -r 'include "/var/www/html/wp-includes/version.php"; echo $wp_version;')"
PHP_VER="$(docker run --rm "$IMAGE" php -r 'echo PHP_VERSION;')"
echo "WordPress ${WP_VER} on PHP ${PHP_VER}"
grep -qE '^[0-9]+\.[0-9]+' <<<"$WP_VER"
echo "IMAGE_VERSION=${WP_VER}"

docker run --rm "$IMAGE" bash -euo pipefail -c '
    test -f /var/www/html/wp-includes/version.php
    test -f /var/www/html/wp-config-sample.php
    test -d /var/www/html/wp-content
    test ! -e /var/www/html/wp-config.php
    test ! -e /tmp/resolve-wp-version.php
    test ! -e /tmp/verify-wp-checksums.php
'

docker run -d \
    --name "$CONTAINER_NAME" \
    --security-opt=no-new-privileges \
    --cap-drop=ALL \
    --cap-add=SETGID \
    --cap-add=SETUID \
    --cap-add=NET_BIND_SERVICE \
    -p 127.0.0.1:0:80 \
    "$IMAGE" >/dev/null

PORT="$(docker port "$CONTAINER_NAME" 80/tcp | head -n 1 | awk -F: '{print $NF}')"
if [[ -z "$PORT" ]]; then
    echo "Failed to resolve mapped HTTP port" >&2
    exit 1
fi

READY=0
for _ in $(seq 1 30); do
    if curl -sS -m 2 -o /dev/null "http://127.0.0.1:${PORT}/"; then
        READY=1
        break
    fi
    sleep 0.5
done

if [[ "$READY" -ne 1 ]]; then
    echo "Apache did not become ready on port ${PORT}" >&2
    docker logs "$CONTAINER_NAME" >&2 || true
    exit 1
fi

HEADERS="$(curl -sSI -m 2 "http://127.0.0.1:${PORT}/" | tr -d '\r')"
if grep -qi '^X-Powered-By:' <<<"$HEADERS"; then
    echo "Unexpected X-Powered-By header leaked" >&2
    echo "$HEADERS" >&2
    exit 1
fi
if ! grep -qi '^Server: Apache$' <<<"$HEADERS"; then
    echo "Expected Server: Apache header" >&2
    echo "$HEADERS" >&2
    exit 1
fi
if ! grep -qi '^Location: .*/wp-admin/setup-config\.php$' <<<"$HEADERS"; then
    echo "Expected stock WordPress redirect to setup-config.php" >&2
    echo "$HEADERS" >&2
    exit 1
fi

docker stop -t 15 "$CONTAINER_NAME" >/dev/null
echo "wordpress smoke test passed."
