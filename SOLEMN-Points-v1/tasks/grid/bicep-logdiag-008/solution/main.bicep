@description('Azure region for all resources.')
param location string = resourceGroup().location

@description('Name of the Log Analytics workspace that holds patch assessment data.')
param workspaceName string = 'law-patchcompliance'

@description('Name of the storage account that receives generated compliance reports.')
param storageAccountName string = 'stpatchreports'

@description('Object id of the Function App managed identity that reads patch data.')
param functionAppPrincipalId string

@description('Object id of the reporting service principal that publishes compliance summaries.')
param reportingPrincipalId string

var monitoringReaderRoleId = subscriptionResourceId('Microsoft.Authorization/roleDefinitions', '43d0d8ad-25c7-4714-9337-8ba259a9fe05')
var blobDataContributorRoleId = subscriptionResourceId('Microsoft.Authorization/roleDefinitions', 'ba92f5b4-2d11-453d-a403-e96b0029c9fe')

resource workspace 'Microsoft.OperationalInsights/workspaces@2022-10-01' = {
  name: workspaceName
  location: location
  properties: {
    sku: {
      name: 'PerGB2018'
    }
    retentionInDays: 30
  }
}

resource storageAccount 'Microsoft.Storage/storageAccounts@2023-01-01' = {
  name: storageAccountName
  location: location
  sku: {
    name: 'Standard_LRS'
  }
  kind: 'StorageV2'
  properties: {
    accessTier: 'Hot'
    minimumTlsVersion: 'TLS1_2'
  }
}

// The Function App reads patch assessment data from the workspace.
resource functionMonitoringReader 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(resourceGroup().id, functionAppPrincipalId, monitoringReaderRoleId)
  properties: {
    roleDefinitionId: monitoringReaderRoleId
    principalId: functionAppPrincipalId
    principalType: 'ServicePrincipal'
  }
}

// The reporting service principal also reads the workspace to build summaries.
resource reportingMonitoringReader 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(resourceGroup().id, reportingPrincipalId, monitoringReaderRoleId)
  properties: {
    roleDefinitionId: monitoringReaderRoleId
    principalId: reportingPrincipalId
    principalType: 'ServicePrincipal'
  }
}

// The Function App writes generated reports to the storage account.
resource functionBlobContributor 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(resourceGroup().id, functionAppPrincipalId, blobDataContributorRoleId)
  properties: {
    roleDefinitionId: blobDataContributorRoleId
    principalId: functionAppPrincipalId
    principalType: 'ServicePrincipal'
  }
}
