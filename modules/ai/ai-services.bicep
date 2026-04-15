@description('Prefix for resource naming')
param prefix string

@description('Environment name (dev, staging, prod)')
param environment string

@description('Azure region for deployment')
param location string = resourceGroup().location

@description('SKU name for AI Services')
@allowed(['F0', 'S0'])
param skuName string = 'S0'

@description('Whether to allow public network access')
param publicNetworkAccess bool = true

@description('Tags to apply to all resources')
param tags object = {}

@description('Log Analytics Workspace ID for diagnostic settings')
param logAnalyticsWorkspaceId string = ''

var aiServicesName = '${prefix}-aif-${environment}'

resource aiServices 'Microsoft.CognitiveServices/accounts@2024-10-01' = {
  name: aiServicesName
  location: location
  tags: tags
  kind: 'CognitiveServices'
  identity: {
    type: 'SystemAssigned'
  }
  sku: {
    name: skuName
  }
  properties: {
    publicNetworkAccess: publicNetworkAccess ? 'Enabled' : 'Disabled'
    disableLocalAuth: false
  }
}

resource diagnosticSettings 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = if (!empty(logAnalyticsWorkspaceId)) {
  name: '${aiServicesName}-diag'
  scope: aiServices
  properties: {
    workspaceId: logAnalyticsWorkspaceId
    logs: [
      {
        category: 'Audit'
        enabled: true
      }
      {
        category: 'RequestResponse'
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

@description('Resource ID of the AI Services account')
output aiServicesId string = aiServices.id

@description('Endpoint URL of the AI Services account')
output endpoint string = aiServices.properties.endpoint

@description('Principal ID of the system-assigned managed identity')
output principalId string = aiServices.identity.principalId

@description('Name of the AI Services account')
output aiServicesName string = aiServices.name
