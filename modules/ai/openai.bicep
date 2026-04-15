@description('Prefix for resource naming')
param prefix string

@description('Environment name (dev, staging, prod)')
param environment string

@description('Azure region for deployment')
param location string = resourceGroup().location

@description('SKU name for Azure OpenAI')
@allowed(['S0'])
param skuName string = 'S0'

@description('Model name to deploy')
param modelName string = 'gpt-4o'

@description('Model version to deploy')
param modelVersion string = '2024-08-06'

@description('Model deployment capacity (in thousands of tokens per minute)')
param deploymentCapacity int = 10

@description('Whether to allow public network access')
param publicNetworkAccess bool = true

@description('Tags to apply to all resources')
param tags object = {}

@description('Log Analytics Workspace ID for diagnostic settings')
param logAnalyticsWorkspaceId string = ''

var openAiName = '${prefix}-oai-${environment}'

resource openAi 'Microsoft.CognitiveServices/accounts@2024-10-01' = {
  name: openAiName
  location: location
  tags: tags
  kind: 'OpenAI'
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

resource modelDeployment 'Microsoft.CognitiveServices/accounts/deployments@2024-10-01' = {
  parent: openAi
  name: modelName
  sku: {
    name: 'Standard'
    capacity: deploymentCapacity
  }
  properties: {
    model: {
      format: 'OpenAI'
      name: modelName
      version: modelVersion
    }
  }
}

resource diagnosticSettings 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = if (!empty(logAnalyticsWorkspaceId)) {
  name: '${openAiName}-diag'
  scope: openAi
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

@description('Resource ID of the Azure OpenAI account')
output openAiId string = openAi.id

@description('Endpoint URL of the Azure OpenAI account')
output endpoint string = openAi.properties.endpoint

@description('Principal ID of the system-assigned managed identity')
output principalId string = openAi.identity.principalId

@description('Name of the Azure OpenAI account')
output openAiName string = openAi.name
