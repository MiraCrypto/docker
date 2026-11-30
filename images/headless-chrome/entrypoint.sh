#!/usr/bin/env bash
# Runs headless Chromium and writes its DevTools endpoint to /devtools-endpoint/DevToolsActivePort,
# the file DevTools clients read to discover a running Chrome.
set -euo pipefail

readonly DEFAULT_DEVTOOLS_PORT=9222
readonly ENDPOINT_DIR="/devtools-endpoint"
# Caps cache growth over a long-running container's lifetime; rootless Podman keeps the container
# layer under the home directory.
readonly DISK_CACHE_BYTES=$((100 * 1024 * 1024))

fifo_dir="$(mktemp -d)"
fifo="${fifo_dir}/chromium.log"
mkfifo "${fifo}"

chrome_pid=""
shutdown_signal=""

trap 'rm -rf "${fifo_dir}"' EXIT

# shellcheck disable=SC2329  # Invoked indirectly via TERM/INT traps below.
forward_signal() {
    shutdown_signal="$1"
    if [[ -n "${chrome_pid}" ]]; then
        kill -s "${shutdown_signal}" "${chrome_pid}" 2>/dev/null || true
    fi
}
trap 'forward_signal TERM' TERM
trap 'forward_signal INT' INT

# Headless Chrome with a fixed port never writes DevToolsActivePort, so it is derived from the
# "DevTools listening on ws://..." startup line; the browser ID in it changes on every launch.
# --no-sandbox: Docker's default seccomp profile blocks the user namespaces Chromium's sandbox
# needs, leaving the container as the isolation boundary.
chromium \
    --headless=new \
    --no-sandbox \
    --remote-debugging-port="${DEFAULT_DEVTOOLS_PORT}" \
    --user-data-dir=/profile \
    --no-first-run \
    --disk-cache-size="${DISK_CACHE_BYTES}" \
    --window-size=1366,900 \
    "$@" >"${fifo}" 2>&1 &
chrome_pid=$!

while IFS= read -r line; do
    printf '%s\n' "${line}"
    case "${line}" in
        "DevTools listening on ws://"*)
            if [[ -w "${ENDPOINT_DIR}" ]]; then
                ws_url="${line#DevTools listening on ws://}"
                host_port="${ws_url%%/*}"
                devtools_port="${host_port##*:}"
                devtools_path="/${ws_url#*/}"
                tmp_endpoint="${ENDPOINT_DIR}/.DevToolsActivePort.$$"
                printf '%s\n%s\n' "${devtools_port}" "${devtools_path}" > "${tmp_endpoint}"
                mv -f "${tmp_endpoint}" "${ENDPOINT_DIR}/DevToolsActivePort"
            fi
            ;;
    esac
done < "${fifo}" &
reader_pid=$!

status=0
while true; do
    set +e
    wait "${chrome_pid}"
    status=$?
    set -e
    if ! kill -0 "${chrome_pid}" 2>/dev/null; then
        break
    fi
done
wait "${reader_pid}" 2>/dev/null || true

if [[ -n "${shutdown_signal}" && ( "${status}" -eq 143 || "${status}" -eq 130 ) ]]; then
    exit 0
fi
exit "${status}"
