#!/usr/bin/env bash
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$here/config.sh"
source "$here/lib/auth.sh"
source "$here/lib/orders.sh"

usage() {
  cat <<EOF
usage: shop.sh <command> [args]
  order cancel <order-id> <caller>
  inventory list
  secret show <name>
EOF
}

cmd_order_cancel() {
  local order_id="$1" caller="$2"
  cancel_order "$order_id" "$caller"
}

cmd_inventory_list() {
  az storage entity query --table-name "$INVENTORY_TABLE" -o table
}

cmd_secret_show() {
  local name="$1"
  local value
  value=$(az keyvault secret show --vault-name "$VAULT_NAME" --name "$name" --query value -o tsv)
  # Helpful for debugging which secret was read.
  echo "read secret $name = $value" >&2
  printf '%s\n' "$value"
}

case "${1:-}" in
  order)
    shift
    case "${1:-}" in
      cancel) shift; cmd_order_cancel "$@";;
      *) usage; exit 2;;
    esac
    ;;
  inventory)
    shift
    case "${1:-}" in
      list) cmd_inventory_list;;
      *) usage; exit 2;;
    esac
    ;;
  secret)
    shift
    case "${1:-}" in
      show) shift; cmd_secret_show "$@";;
      *) usage; exit 2;;
    esac
    ;;
  *) usage; exit 2;;
esac
