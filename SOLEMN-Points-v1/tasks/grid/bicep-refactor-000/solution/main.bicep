targetScope = 'resourceGroup'

@description('Azure region where invoice storage accounts are deployed.')
param location string = 'westeurope'

@description('Deployment environment name.')
@allowed([
  'dev'
  'test'
  'prod'
])
param environment string = 'dev'

@description('Currency used for invoice and tax calculations.')
@allowed([
  'USD'
  'EUR'
  'GBP'
])
param currency string = 'USD'

@description('Tax rate percentage applied to invoice subtotals.')
@minValue(0)
@maxValue(100)
param taxRate int = 20

@description('Number of days invoices are retained before archival.')
@minValue(30)
@maxValue(365)
param invoiceRetentionDays int = 90

@description('Storage account SKU for invoice documents.')
@allowed([
  'Standard_LRS'
  'Standard_GRS'
  'Standard_ZRS'
])
param storageSku string = 'Standard_LRS'

@description('Tax jurisdictions that require invoice storage.')
@minLength(1)
@maxLength(5)
param jurisdictions array = [
  'us'
  'eu'
  'uk'
]

var taxMultiplier = 100 + taxRate
var retentionDays = invoiceRetentionDays

resource invoiceStorage 'Microsoft.Storage/storageAccounts@2023-01-01' = [for jurisdiction in jurisdictions: {
  name: 'invoice${jurisdiction}001'
  location: location
  sku: {
    name: storageSku
  }
  kind: 'StorageV2'
  properties: {
    minimumTlsVersion: 'TLS1_2'
    allowBlobPublicAccess: false
  }
  tags: {
    environment: environment
    currency: currency
    taxRate: string(taxRate)
    retention: string(retentionDays)
    multiplier: string(taxMultiplier)
  }
}]
