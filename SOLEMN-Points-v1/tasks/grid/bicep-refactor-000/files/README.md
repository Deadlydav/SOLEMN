# Invoice & Tax Storage

Deploys the storage accounts used by the invoice and tax calculation service.

Each tax jurisdiction gets its own storage account for invoice documents.

## Deploy

```bash
az deployment group create --resource-group <rg> --template-file main.bicep
```
