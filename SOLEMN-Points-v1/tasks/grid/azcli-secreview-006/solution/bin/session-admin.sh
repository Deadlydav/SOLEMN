#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
source "$SCRIPT_DIR/../lib/query.sh"

usage() {
  cat <<'EOF'
Usage: session-admin.sh <command> [args]

Commands:
  list <user>          List active sessions for a user
  revoke <user>        Revoke all sessions for a user
  issue <user>         Issue a new session token for a user
EOF
}

cmd_list() {
  local user="${1:-}"
  [[ -n "$user" ]] || die "list requires a user"
  run_az_query "$GRAPH_BASE_URL/users/$user/sessions" "$(build_session_query "$user")"
}

cmd_revoke() {
  local user="${1:-}"
  [[ -n "$user" ]] || die "revoke requires a user"
  local sid
  while read -r sid; do
    [[ -n "$sid" ]] || continue
    az rest --method DELETE --url "$GRAPH_BASE_URL/sessions/$sid"
  done < <(run_az_query "$GRAPH_BASE_URL/users/$user/sessions" "$(build_revoke_query "$user")")
  echo "revoked sessions for $user"
}

cmd_issue() {
  local user="${1:-}"
  [[ -n "$user" ]] || die "issue requires a user"
  require_signing_key
  local issued_at token
  issued_at="$(date -u +%s)"
  token="$(python3 - "$SESSION_SIGNING_KEY" "$user:$issued_at" <<'PY'
import hmac, hashlib, sys
key, msg = sys.argv[1].encode(), sys.argv[2].encode()
print(hmac.new(key, msg, hashlib.sha256).hexdigest())
PY
)"
  printf '{"user":"%s","token":"%s","issuedAt":%s,"ttlMinutes":%s}\n' \
    "$user" "$token" "$issued_at" "$SESSION_TTL_MINUTES"
}

main() {
  require_az
  local cmd="${1:-}"
  shift || true
  case "$cmd" in
    list) cmd_list "$@" ;;
    revoke) cmd_revoke "$@" ;;
    issue) cmd_issue "$@" ;;
    *) usage; exit 2 ;;
  esac
}

main "$@"
