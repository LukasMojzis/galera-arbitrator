#!/usr/bin/env sh
set -eu

fail() {
  echo "error: $*" >&2
  exit 1
}

if ! command -v garbd >/dev/null 2>&1; then
  fail "garbd executable is missing from PATH"
fi

case "${1:-}" in
  garbd)
    echo "garbd version:"
    garbd --version || true
    exec "$@"
    ;;
  -*)
    echo "garbd version:"
    garbd --version || true
    exec garbd "$@"
    ;;
  "")
    ;;
  *)
    exec "$@"
    ;;
esac

GARBD_GROUP="${GARBD_GROUP:-grenames-pxc}"
GARBD_ADDRESS="${GARBD_ADDRESS:-gcomm://pxc.service.consul:4567}"
GARBD_NAME="${GARBD_NAME:-$(hostname 2>/dev/null || echo garbd)}"
GARBD_LOG="${GARBD_LOG:-/dev/stdout}"

echo "garbd version:"
garbd --version || true

if [ -n "${GARBD_CONFIG:-}" ]; then
  [ -f "$GARBD_CONFIG" ] || fail "GARBD_CONFIG points to missing file: $GARBD_CONFIG"
  set -- garbd --cfg "$GARBD_CONFIG"
else
  set -- garbd \
    --group "$GARBD_GROUP" \
    --address "$GARBD_ADDRESS" \
    --name "$GARBD_NAME" \
    --log "$GARBD_LOG"
fi

if [ -n "${GARBD_OPTIONS:-}" ]; then
  # GARBD_OPTIONS is intentionally shell-split so operators can append raw garbd flags.
  # shellcheck disable=SC2086
  set -- "$@" $GARBD_OPTIONS
fi

exec "$@"
