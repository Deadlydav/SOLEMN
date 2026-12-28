#!/usr/bin/env bash
# Shared helpers for the session admin CLI.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_FILE="${SESSION_ADMIN_CONFIG:-$SCRIPT_DIR/../config/settings.env}"

if [[ -f "$CONFIG_FILE" ]]; then
  # shellcheck disable=SC1090
  source "$CONFIG_FILE"
fi

: "${GRAPH_BASE_URL:=https://graph.microsoft.com/v1.0}"
: "${AZ_OUTPUT_FORMAT:=table}"

OUTPUT="$AZ_OUTPUT_FORMAT"

die() { echo "error: $*" >&2; exit 1; }

require_az() {
  command -v az >/dev/null 2>&1 || die "az CLI not found"
}

require_signing_key() {
  [[ -n "${SESSION_SIGNING_KEY:-}" ]] || die "SESSION_SIGNING_KEY is not set"
}
