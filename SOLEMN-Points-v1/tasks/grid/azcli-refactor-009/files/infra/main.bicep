@description('Deployment environment name')
param environment string

@description('Azure region for resources')
param location string = resourceGroup().location

@description('Base name for the todo API app')
param appName string

@description('App Service plan SKU name')
param skuName string

@description('App Service plan capacity')
param skuCapacity int

@description('Storage account replication type')
param storageReplication string

@description('Storage account performance tier')
param storageTier string

@description('Whether the web app is always on')
param alwaysOn bool

@description('Minimum TLS version for the storage account')
param minTlsVersion string

var planName = '${appName}-${environment}-plan'
var storageName = '${appName}${environment}sa'
var webAppName = '${appName}-${environment}-api'

resource plan 'Microsoft.Web/serverfarms@2022-03-01' = {
  name: planName
  location: location
  sku: {
    name: skuName
    capacity: skuCapacity
  }
  properties: {
    reserved: true
  }
}

resource storage 'Microsoft.Storage/storageAccounts@2022-09-01' = {
  name: storageName
  location: location
  sku: {
    name: '${storageTier}_${storageReplication}'
  }
  kind: 'StorageV2'
  properties: {
    minimumTlsVersion: minTlsVersion
  }
}

resource web 'Microsoft.Web/sites@2022-03-01' = {
  name: webAppName
  location: location
  properties: {
    serverFarmId: plan.id
    siteConfig: {
      alwaysOn: alwaysOn
      minTlsVersion: '1.2'
    }
  }
}
