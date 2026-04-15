@description('Prefix for resource naming')
param prefix string

@description('Environment name (dev, staging, prod)')
param environment string

@description('Azure region for deployment')
param location string = resourceGroup().location

@description('SKU name for Redis Cache')
@allowed(['Basic', 'Standard', 'Premium'])
param skuName string = 'Basic'

@description('SKU family (C for Basic/Standard, P for Premium)')
@allowed(['C', 'P'])
param skuFamily string = 'C'

@description('Cache capacity (0-6 for C family, 1-5 for P family)')
@minValue(0)
@maxValue(6)
param capacity int = 0

@description('Whether to allow public network access')
param publicNetworkAccess bool = true

@description('Tags to apply to all resources')
param tags object = {}

@description('Log Analytics Workspace ID for diagnostic settings')
param logAnalyticsWorkspaceId string = ''

var redisName = '${prefix}-redis-${environment}'

resource redisCache 'Microsoft.Cache/redis@2024-11-01' = {
  name: redisName
  location: location
  tags: tags
  properties: {
    sku: {
      name: skuName
      family: skuFamily
      capacity: capacity
    }
    enableNonSslPort: false
    minimumTlsVersion: '1.2'
    publicNetworkAccess: publicNetworkAccess ? 'Enabled' : 'Disabled'
    redisConfiguration: {
      'maxmemory-policy': 'allkeys-lru'
    }
  }
}

resource diagnosticSettings 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = if (!empty(logAnalyticsWorkspaceId)) {
  name: '${redisName}-diag'
  scope: redisCache
  properties: {
    workspaceId: logAnalyticsWorkspaceId
    logs: [
      {
        category: 'ConnectedClientList'
        enabled: true
      }
    ]
    metrics: [
      {
        category: 'AllMetrics'
        enabled: true
      }
    ]
  }
}

@description('Resource ID of the Redis Cache')
output redisId string = redisCache.id

@description('Hostname of the Redis Cache')
output hostname string = redisCache.properties.hostName

@description('SSL port of the Redis Cache')
output sslPort int = redisCache.properties.sslPort

@description('Name of the Redis Cache')
output redisName string = redisCache.name
