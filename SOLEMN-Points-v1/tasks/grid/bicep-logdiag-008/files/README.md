# Patch compliance reporting

Infrastructure for the patch compliance reporting pipeline.

- `main.bicep` provisions the Log Analytics workspace that stores patch assessment
  data, the storage account that receives the generated compliance reports, and the
  RBAC role assignments used by the Function App and the reporting service principal.
- `deploy.log` is the output of the most recent `az deployment group create` run.

Deploy with:

```bash
az deployment group create \
  --resource-group rg-patchcompliance \
  --template-file main.bicep \
  --parameters functionAppPrincipalId=<object-id> reportingPrincipalId=<object-id>
```
