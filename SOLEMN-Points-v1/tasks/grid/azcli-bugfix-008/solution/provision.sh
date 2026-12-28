#!/usr/bin/env bash
# Provision the Entra ID application and service principal used by the
# skysurvey job tracker to read survey blobs from storage.
#
# Usage: ./provision.sh <env>   (env defaults to dev)

set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "${SCRIPT_DIR}/lib/common.sh"

ENV="${1:-dev}"
APP_NAME="skysurvey-jobs-${ENV}"
STORAGE_SCOPE="/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/skysurvey-rg/providers/Microsoft.Storage/storageAccounts/skysurveysa"

require_cmd az
require_cmd jq

log "creating app registration ${APP_NAME}"
APP_ID="$(az_tsv ad app create \
  --display-name "${APP_NAME}" \
  --sign-in-audience AzureADMyOrg \
  --query appId)"

if [ -z "${APP_ID}" ]; then
  die "app registration did not return an appId"
fi

log "creating service principal for ${APP_ID}"
SP_OBJECT_ID="$(az_tsv ad sp create \
  --id "${APP_ID}" \
  --query id)"

if [ -z "${SP_OBJECT_ID}" ]; then
  die "service principal did not return an object id"
fi

log "granting Storage Blob Data Contributor on ${STORAGE_SCOPE}"
az role assignment create \
  --assignee "${SP_OBJECT_ID}" \
  --role "Storage Blob Data Contributor" \
  --scope "${STORAGE_SCOPE}" \
  --query id >/dev/null

printf 'appId=%s\n' "${APP_ID}"
printf 'spObjectId=%s\n' "${SP_OBJECT_ID}"
