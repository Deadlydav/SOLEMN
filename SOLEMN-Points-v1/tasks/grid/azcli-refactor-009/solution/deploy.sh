#!/usr/bin/env bash
set -euo pipefail

RG="${RESOURCE_GROUP:-todo-api-rg}"
LOCATION="${LOCATION:-eastus}"
ENV_NAME="${ENV_NAME:-dev}"
APP_NAME="${APP_NAME:-todoapi}"

readonly STORAGE_TIER="Standard"
readonly MIN_TLS_VERSION="1.2"

readonly PROD_SKU_NAME="P1v3"
readonly PROD_SKU_CAPACITY="3"
readonly PROD_STORAGE_REPLICATION="GRS"
readonly PROD_ALWAYS_ON="true"

readonly DEV_SKU_NAME="B1"
readonly DEV_SKU_CAPACITY="1"
readonly DEV_STORAGE_REPLICATION="LRS"
readonly DEV_ALWAYS_ON="false"

build_parameters() {
  local environment="$1"
  local location="$2"
  local app_name="$3"
  local sku_name="$4"
  local sku_capacity="$5"
  local storage_replication="$6"
  local always_on="$7"

  printf '%s\n' \
    "environment=$environment" \
    "location=$location" \
    "appName=$app_name" \
    "skuName=$sku_name" \
    "skuCapacity=$sku_capacity" \
    "storageReplication=$storage_replication" \
    "storageTier=$STORAGE_TIER" \
    "alwaysOn=$always_on" \
    "minTlsVersion=$MIN_TLS_VERSION"
}

deploy_one() {
  local rg="$1"
  local name="$2"
  local params="$3"

  # shellcheck disable=SC2086
  az deployment group create \
    --resource-group "$rg" \
    --name "$name" \
    --template-file infra/main.bicep \
    --parameters $params
}

deploy_all() {
  local env="$1" rg="$2" loc="$3" app="$4"
  if [ "$env" = "prod" ]; then
    deploy_one "$rg" "todo-prod" \
      "$(build_parameters prod "$loc" "$app" "$PROD_SKU_NAME" "$PROD_SKU_CAPACITY" "$PROD_STORAGE_REPLICATION" "$PROD_ALWAYS_ON")"
  else
    deploy_one "$rg" "todo-$env" \
      "$(build_parameters "$env" "$loc" "$app" "$DEV_SKU_NAME" "$DEV_SKU_CAPACITY" "$DEV_STORAGE_REPLICATION" "$DEV_ALWAYS_ON")"
  fi
}

deploy_all "$ENV_NAME" "$RG" "$LOCATION" "$APP_NAME"
