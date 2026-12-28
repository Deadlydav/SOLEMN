#!/usr/bin/env bash
# Order management for the shop.

orders_table="${ORDERS_TABLE:-orders}"

get_order() {
  local order_id="$1"
  az storage entity show --table-name "$orders_table" \
     --partition-key "order" --row-key "$order_id" -o json 2>/dev/null
}

cancel_order() {
  local order_id="$1" caller="$2"
  local order
  order=$(get_order "$order_id") || { echo "error: order not found" >&2; return 1; }
  az storage entity merge --table-name "$orders_table" \
     --entity PartitionKey=order RowKey="$order_id" Status=cancelled -o none
  echo "order $order_id cancelled by $caller"
}
