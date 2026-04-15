targetScope = 'subscription'

@description('Pricing tier for Defender for Cloud plans')
@allowed(['Free', 'Standard'])
param pricingTier string = 'Free'

@description('Resource types to enable Defender for')
param resourceTypes string[] = [
  'AppServices'
  'KeyVaults'
  'StorageAccounts'
  'CosmosDBs'
  'OpenSourceRelationalDatabases'
]

resource defenderPricing 'Microsoft.Security/pricings@2024-01-01' = [
  for resourceType in resourceTypes: {
    name: resourceType
    properties: {
      pricingTier: pricingTier
    }
  }
]
