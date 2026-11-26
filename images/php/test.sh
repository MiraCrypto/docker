#!/usr/bin/env bash
set -euo pipefail

IMAGE="${1:?Usage: test.sh <image>}"
CONTAINER_NAME="test-php-$$"
TMP_DOCROOT="$(mktemp -d)"

cleanup() {
    docker rm -f "$CONTAINER_NAME" >/dev/null 2>&1 || true
    rm -rf "$TMP_DOCROOT"
}
trap cleanup EXIT

PHP_VERSION_OUT="$(docker run --rm "$IMAGE" php -v 2>&1)"
echo "$PHP_VERSION_OUT" | head -n 1
if grep -qiE 'warning|deprecated' <<<"$PHP_VERSION_OUT"; then
    echo "Unexpected PHP startup warning:" >&2
    echo "$PHP_VERSION_OUT" >&2
    exit 1
fi
RESOLVED_VERSION="$(docker run --rm "$IMAGE" php -r 'echo PHP_VERSION;')"
echo "IMAGE_VERSION=${RESOLVED_VERSION}"

docker run --rm "$IMAGE" apache2ctl -t

MODULES="$(docker run --rm "$IMAGE" php -m)"
for required_mod in bcmath curl gd imagick intl mbstring mysqli pdo_mysql sodium sqlite3 xml zip "Zend OPcache"; do
    if ! grep -Fxq "$required_mod" <<<"$MODULES"; then
        echo "Missing required PHP module: ${required_mod}" >&2
        exit 1
    fi
done

printf '<?php echo "php-" . PHP_MAJOR_VERSION . "." . PHP_MINOR_VERSION;' > "$TMP_DOCROOT/index.php"
chmod 0755 "$TMP_DOCROOT"
chmod 0644 "$TMP_DOCROOT/index.php"

docker run -d \
    --name "$CONTAINER_NAME" \
    --security-opt=no-new-privileges \
    --cap-drop=ALL \
    --cap-add=SETGID \
    --cap-add=SETUID \
    --cap-add=NET_BIND_SERVICE \
    -p 127.0.0.1:0:80 \
    -v "$TMP_DOCROOT:/var/www/html:ro" \
    "$IMAGE" >/dev/null

PORT="$(docker port "$CONTAINER_NAME" 80/tcp | head -n 1 | awk -F: '{print $NF}')"
if [[ -z "$PORT" ]]; then
    echo "Failed to resolve mapped HTTP port" >&2
    exit 1
fi

READY=0
for _ in $(seq 1 30); do
    if curl -fsS -m 2 "http://127.0.0.1:${PORT}/" >/dev/null 2>&1; then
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

BODY="$(curl -fsS -m 2 "http://127.0.0.1:${PORT}/")"
echo "HTTP body: $BODY"
grep -qE '^php-[0-9]+\.[0-9]+$' <<<"$BODY"

HEADERS="$(curl -sSI -m 2 "http://127.0.0.1:${PORT}/" | tr -d '\r')"
if grep -qi '^X-Powered-By:' <<<"$HEADERS"; then
    echo "Unexpected X-Powered-By header leaked" >&2
    echo "$HEADERS" >&2
    exit 1
fi
if ! grep -qi '^Server: Apache$' <<<"$HEADERS"; then
    echo "Expected hardened Server: Apache header" >&2
    echo "$HEADERS" >&2
    exit 1
fi

docker stop -t 15 "$CONTAINER_NAME" >/dev/null
echo "php smoke test passed."
