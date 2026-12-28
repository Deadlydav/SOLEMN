# skysurvey provisioning

Creates the Entra ID application registration and service principal that the
drone survey job tracker uses to read survey blobs from Azure Storage.

## Usage

```bash
./provision.sh dev
```

The script requires the Azure CLI (`az`) and `jq` on PATH, and an authenticated
session with permission to create app registrations and role assignments.
