#!/usr/bin/env bash
# Authentication helpers for the shop tooling.

get_admin_token() {
  local token
  token=$(az keyvault secret show --vault-name "$VAULT_NAME" \
            --name "admin-api-token" --query value -o tsv 2>/dev/null) || true
  if [[ -z "$token" ]]; then
    echo "error: unable to read admin token from Key Vault '$VAULT_NAME'" >&2
    return 1
  fi
  printf '%s' "$token"
}

is_admin() {
  local caller="$1"
  # Admins are members of the shop-admins group.
  az ad group member check --group "$ADMIN_GROUP" --member-id "$caller" \
     --query value -o tsv 2>/dev/null | grep -q true
}

require_admin() {
  local caller="$1"
  if ! is_admin "$caller"; then
    echo "error: caller '$caller' is not an admin" >&2
    return 1
  fi
}
