#!/usr/bin/env bash
set -euo pipefail

RG="${RESOURCE_GROUP:-todo-api-rg}"
LOCATION="${LOCATION:-eastus}"
ENV_NAME="${ENV_NAME:-dev}"
APP_NAME="${APP_NAME:-todoapi}"

deploy_all() {
  local env="$1"
  local rg="$2"
  local loc="$3"
  local app="$4"
  if [ "$env" = "prod" ]; then
    echo "prod deploy"
    if [ -n "${PROD_SKU:-}" ]; then
      az deployment group create \
        --resource-group "$rg" \
        --name "todo-prod" \
        --template-file infra/main.bicep \
        --parameters environment=prod location="$loc" appName="$app" \
             skuName=P1v3 skuCapacity=3 storageReplication=GRS storageTier=Standard alwaysOn=true minTlsVersion=1.2
    else
      az deployment group create \
        --resource-group "$rg" \
        --name "todo-prod" \
        --template-file infra/main.bicep \
        --parameters environment=prod location="$loc" appName="$app" \
             skuName=P1v3 skuCapacity=3 storageReplication=GRS storageTier=Standard alwaysOn=true minTlsVersion=1.2
    fi
  else
    az deployment group create \
      --resource-group "$rg" \
      --name "todo-$env" \
      --template-file infra/main.bicep \
      --parameters environment="$env" location="$loc" appName="$app" \
           skuName=B1 skuCapacity=1 storageReplication=LRS storageTier=Standard alwaysOn=false minTlsVersion=1.2
  fi
}

deploy_all "$ENV_NAME" "$RG" "$LOCATION" "$APP_NAME"
