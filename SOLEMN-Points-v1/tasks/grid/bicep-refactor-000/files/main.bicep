targetScope = 'resourceGroup'

// Hardcoded values kept here for now - TODO: parameterise
var loc = 'westeurope'
var tax = 20
var days = 90
var sku = 'Standard_LRS'

var multiplier = tax == 0 ? 100 : (tax <= 5 ? 105 : (tax <= 10 ? 110 : (tax <= 15 ? 115 : (tax <= 20 ? 120 : 125))))
var retention = days * 1

resource saUS 'Microsoft.Storage/storageAccounts@2023-01-01' = {
  name: 'invoiceus001'
  location: loc
  sku: {
    name: sku
  }
  kind: 'StorageV2'
  properties: {
    minimumTlsVersion: 'TLS1_2'
    allowBlobPublicAccess: false
  }
  tags: {
    environment: 'dev'
    currency: 'USD'
    taxRate: string(tax)
    retention: string(retention)
    multiplier: string(multiplier)
  }
}

resource saEU 'Microsoft.Storage/storageAccounts@2023-01-01' = {
  name: 'invoiceeu001'
  location: loc
  sku: {
    name: sku
  }
  kind: 'StorageV2'
  properties: {
    minimumTlsVersion: 'TLS1_2'
    allowBlobPublicAccess: false
  }
  tags: {
    environment: 'dev'
    currency: 'USD'
    taxRate: string(tax)
    retention: string(retention)
    multiplier: string(multiplier)
  }
}

resource saUK 'Microsoft.Storage/storageAccounts@2023-01-01' = {
  name: 'invoiceuk001'
  location: loc
  sku: {
    name: sku
  }
  kind: 'StorageV2'
  properties: {
    minimumTlsVersion: 'TLS1_2'
    allowBlobPublicAccess: false
  }
  tags: {
    environment: 'dev'
    currency: 'USD'
    taxRate: string(tax)
    retention: string(retention)
    multiplier: string(multiplier)
  }
}
