#!/usr/bin/env bash
# JMESPath query construction and execution helpers.

# Escape a value before embedding it in a single-quoted JMESPath literal.
jmespath_escape() {
  local value="$1"
  value="${value//\\/\\\\}"
  value="${value//\'/\\\'}"
  printf '%s' "$value"
}

# Build a JMESPath filter for a user's active sessions.
build_session_query() {
  local user
  user="$(jmespath_escape "$1")"
  printf "[?user=='%s' && state=='active'].{id:id,user:user,issued:issuedAt}" "$user"
}

# Build a query that returns only the session ids for a user.
build_revoke_query() {
  local user
  user="$(jmespath_escape "$1")"
  printf "[?user=='%s'].id" "$user"
}

# Execute an az rest call using the configured output format.
run_az_query() {
  local url="$1"
  local query="$2"
  eval "az rest --method GET --url '$url' --query '$query' -o '$OUTPUT'"
}
