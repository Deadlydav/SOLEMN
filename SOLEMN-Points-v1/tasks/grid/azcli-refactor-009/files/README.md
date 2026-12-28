# Todo API infrastructure

Deploys the Azure resources for the todo/notes REST API:

- App Service plan
- Storage account
- Web app

## Usage

```bash
RESOURCE_GROUP=my-rg LOCATION=westus2 ENV_NAME=dev APP_NAME=todoapi ./deploy.sh
```

Set `ENV_NAME=prod` for the production SKU.
