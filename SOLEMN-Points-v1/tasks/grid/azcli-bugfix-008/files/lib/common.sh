#!/usr/bin/env bash
# Shared helpers for skysurvey provisioning scripts.

set -euo pipefail

log() {
  printf '[skysurvey] %s\n' "$*" >&2
}

die() {
  printf '[skysurvey] ERROR: %s\n' "$*" >&2
  exit 1
}

require_cmd() {
  command -v "$1" >/dev/null 2>&1 || die "missing required command: $1"
}

# az_tsv <args...>
# Runs az with -o tsv and trims carriage returns.
az_tsv() {
  az "$@" -o tsv | tr -d '\r'
}
