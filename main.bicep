// ============================================================================
// Azure AI API Platform — Main Orchestrator
// Deploys all infrastructure modules in dependency order
// ============================================================================

@description('Prefix for resource naming (following Microsoft CAF conventions)')
param prefix string

@description('Environment name')
@allowed(['dev', 'staging', 'prod'])
param environment string

@description('Azure region for deployment')
param location string = resourceGroup().location

@description('Tags to apply to all resources')
param tags object = {}

// Networking
@description('VNet address space')
param vnetAddressPrefix string = '10.0.0.0/16'

@description('App subnet address prefix')
param appSubnetPrefix string = '10.0.1.0/24'

@description('Private endpoint subnet address prefix')
param pepSubnetPrefix string = '10.0.2.0/24'

@description('APIM subnet address prefix')
param apimSubnetPrefix string = '10.0.3.0/24'

// Monitoring
@description('Log Analytics retention in days')
param logRetentionInDays int = 30

// Compute
@description('App Service Plan SKU')
param appServicePlanSku string = 'B1'

@description('Python version for FastAPI')
param pythonVersion string = '3.12'

// APIM
@description('APIM publisher name')
param apimPublisherName string

@description('APIM publisher email')
param apimPublisherEmail string

@description('APIM SKU name')
@allowed(['Consumption', 'Developer', 'Basic', 'Standard', 'Premium'])
param apimSkuName string = 'Developer'

// AI Services
@description('Azure OpenAI model name')
param openAiModelName string = 'gpt-4o'

@description('Azure OpenAI model version')
param openAiModelVersion string = '2024-08-06'

@description('Azure OpenAI deployment capacity (thousands of tokens per minute)')
param openAiDeploymentCapacity int = 10

@description('AI Search SKU')
@allowed(['free', 'basic', 'standard', 'standard2', 'standard3'])
param aiSearchSku string = 'basic'

@description('AI Search replica count')
param aiSearchReplicaCount int = 1

@description('AI Search partition count')
param aiSearchPartitionCount int = 1

// Database
@description('Cosmos DB database name')
param cosmosDbDatabaseName string = 'appdb'

// Storage
@description('Storage account SKU')
@allowed(['Standard_LRS', 'Standard_GRS', 'Standard_RAGRS', 'Standard_ZRS'])
param storageSku string = 'Standard_LRS'

@description('Blob container names')
param storageContainerNames string[] = ['data', 'uploads']

// Cache
@description('Redis SKU name')
@allowed(['Basic', 'Standard', 'Premium'])
param redisSku string = 'Basic'

@description('Redis SKU family')
@allowed(['C', 'P'])
param redisFamily string = 'C'

@description('Redis capacity')
param redisCapacity int = 0

// Security
@description('Defender for Cloud pricing tier')
@allowed(['Free', 'Standard'])
param defenderPricingTier string = 'Free'

@description('Whether to deploy Defender for Cloud (subscription-scoped)')
param deployDefender bool = false

// Private Link
@description('Whether to deploy private endpoints')
param deployPrivateEndpoints bool = false

// ============================================================================
// Phase 1: Networking
// ============================================================================

module nsgApp 'modules/networking/nsg.bicep' = {
  params: {
    prefix: prefix
    environment: environment
    location: location
    purpose: 'app'
    tags: tags
  }
}

module nsgPep 'modules/networking/nsg.bicep' = {
  params: {
    prefix: prefix
    environment: environment
    location: location
    purpose: 'pep'
    tags: tags
  }
}

module vnet 'modules/networking/vnet.bicep' = {
  params: {
    prefix: prefix
    environment: environment
    location: location
    addressPrefix: vnetAddressPrefix
    tags: tags
    subnets: [
      {
        nameSuffix: 'app'
        addressPrefix: appSubnetPrefix
        delegation: 'Microsoft.Web/serverFarms'
        nsgId: nsgApp.outputs.nsgId
        privateEndpointNetworkPolicies: 'Enabled'
      }
      {
        nameSuffix: 'pep'
        addressPrefix: pepSubnetPrefix
        nsgId: nsgPep.outputs.nsgId
        privateEndpointNetworkPolicies: 'Disabled'
      }
      {
        nameSuffix: 'apim'
        addressPrefix: apimSubnetPrefix
        privateEndpointNetworkPolicies: 'Enabled'
      }
    ]
  }
}

// ============================================================================
// Phase 2: Monitoring Foundation
// ============================================================================

module logAnalytics 'modules/monitoring/log-analytics.bicep' = {
  params: {
    prefix: prefix
    environment: environment
    location: location
    retentionInDays: logRetentionInDays
    tags: tags
  }
}

module appInsights 'modules/monitoring/app-insights.bicep' = {
  params: {
    prefix: prefix
    environment: environment
    location: location
    logAnalyticsWorkspaceId: logAnalytics.outputs.workspaceId
    tags: tags
  }
}

// ============================================================================
// Phase 3: Compute + API Layer
// ============================================================================

module appServicePlan 'modules/compute/app-service-plan.bicep' = {
  params: {
    prefix: prefix
    environment: environment
    location: location
    skuName: appServicePlanSku
    tags: tags
  }
}

module appService 'modules/compute/app-service.bicep' = {
  params: {
    prefix: prefix
    environment: environment
    location: location
    appServicePlanId: appServicePlan.outputs.planId
    appInsightsConnectionString: appInsights.outputs.connectionString
    appInsightsInstrumentationKey: appInsights.outputs.instrumentationKey
    subnetId: vnet.outputs.appSubnetId
    pythonVersion: pythonVersion
    logAnalyticsWorkspaceId: logAnalytics.outputs.workspaceId
    tags: tags
  }
}

module apim 'modules/api-management/apim.bicep' = {
  params: {
    prefix: prefix
    environment: environment
    location: location
    publisherName: apimPublisherName
    publisherEmail: apimPublisherEmail
    backendAppServiceHostname: appService.outputs.defaultHostname
    skuName: apimSkuName
    logAnalyticsWorkspaceId: logAnalytics.outputs.workspaceId
    tags: tags
  }
}

// ============================================================================
// Phase 4: AI + Data Services (parallel — no inter-dependencies)
// ============================================================================

module aiServices 'modules/ai/ai-services.bicep' = {
  params: {
    prefix: prefix
    environment: environment
    location: location
    logAnalyticsWorkspaceId: logAnalytics.outputs.workspaceId
    tags: tags
  }
}

module openAi 'modules/ai/openai.bicep' = {
  params: {
    prefix: prefix
    environment: environment
    location: location
    modelName: openAiModelName
    modelVersion: openAiModelVersion
    deploymentCapacity: openAiDeploymentCapacity
    logAnalyticsWorkspaceId: logAnalytics.outputs.workspaceId
    tags: tags
  }
}

module aiSearch 'modules/ai/ai-search.bicep' = {
  params: {
    prefix: prefix
    environment: environment
    location: location
    skuName: aiSearchSku
    replicaCount: aiSearchReplicaCount
    partitionCount: aiSearchPartitionCount
    logAnalyticsWorkspaceId: logAnalytics.outputs.workspaceId
    tags: tags
  }
}

module cosmosDb 'modules/database/cosmos-db.bicep' = {
  params: {
    prefix: prefix
    environment: environment
    location: location
    databaseName: cosmosDbDatabaseName
    logAnalyticsWorkspaceId: logAnalytics.outputs.workspaceId
    tags: tags
  }
}

module storage 'modules/storage/storage-account.bicep' = {
  params: {
    prefix: prefix
    environment: environment
    location: location
    skuName: storageSku
    containerNames: storageContainerNames
    logAnalyticsWorkspaceId: logAnalytics.outputs.workspaceId
    tags: tags
  }
}

module redis 'modules/cache/redis.bicep' = {
  params: {
    prefix: prefix
    environment: environment
    location: location
    skuName: redisSku
    skuFamily: redisFamily
    capacity: redisCapacity
    logAnalyticsWorkspaceId: logAnalytics.outputs.workspaceId
    tags: tags
  }
}

// ============================================================================
// Phase 5: Security
// ============================================================================

module keyVault 'modules/security/key-vault.bicep' = {
  params: {
    prefix: prefix
    environment: environment
    location: location
    logAnalyticsWorkspaceId: logAnalytics.outputs.workspaceId
    tags: tags
  }
}

// Defender for Cloud (subscription-scoped, conditional)
module defender 'modules/security/defender.bicep' = if (deployDefender) {
  scope: subscription()
  params: {
    pricingTier: defenderPricingTier
  }
}

// ============================================================================
// Phase 6: Private Endpoints (conditional)
// ============================================================================

module pepCosmosDb 'modules/private-link/private-endpoint.bicep' = if (deployPrivateEndpoints) {
  params: {
    prefix: prefix
    environment: environment
    location: location
    subnetId: vnet.outputs.pepSubnetId
    privateLinkServiceId: cosmosDb.outputs.cosmosDbId
    groupIds: ['Sql']
    serviceName: 'cosmos'
    vnetId: vnet.outputs.vnetId
    privateDnsZoneName: 'privatelink.documents.azure.com'
    tags: tags
  }
}

module pepStorage 'modules/private-link/private-endpoint.bicep' = if (deployPrivateEndpoints) {
  params: {
    prefix: prefix
    environment: environment
    location: location
    subnetId: vnet.outputs.pepSubnetId
    privateLinkServiceId: storage.outputs.storageId
    groupIds: ['blob']
    serviceName: 'blob'
    vnetId: vnet.outputs.vnetId
    privateDnsZoneName: 'privatelink.blob.${az.environment().suffixes.storage}'
    tags: tags
  }
}

module pepKeyVault 'modules/private-link/private-endpoint.bicep' = if (deployPrivateEndpoints) {
  params: {
    prefix: prefix
    environment: environment
    location: location
    subnetId: vnet.outputs.pepSubnetId
    privateLinkServiceId: keyVault.outputs.keyVaultId
    groupIds: ['vault']
    serviceName: 'kv'
    vnetId: vnet.outputs.vnetId
    privateDnsZoneName: 'privatelink.vaultcore.azure.net'
    tags: tags
  }
}

module pepOpenAi 'modules/private-link/private-endpoint.bicep' = if (deployPrivateEndpoints) {
  params: {
    prefix: prefix
    environment: environment
    location: location
    subnetId: vnet.outputs.pepSubnetId
    privateLinkServiceId: openAi.outputs.openAiId
    groupIds: ['account']
    serviceName: 'oai'
    vnetId: vnet.outputs.vnetId
    privateDnsZoneName: 'privatelink.openai.azure.com'
    tags: tags
  }
}

module pepAiServices 'modules/private-link/private-endpoint.bicep' = if (deployPrivateEndpoints) {
  params: {
    prefix: prefix
    environment: environment
    location: location
    subnetId: vnet.outputs.pepSubnetId
    privateLinkServiceId: aiServices.outputs.aiServicesId
    groupIds: ['account']
    serviceName: 'aif'
    vnetId: vnet.outputs.vnetId
    privateDnsZoneName: 'privatelink.cognitiveservices.azure.com'
    tags: tags
  }
}

module pepAiSearch 'modules/private-link/private-endpoint.bicep' = if (deployPrivateEndpoints) {
  params: {
    prefix: prefix
    environment: environment
    location: location
    subnetId: vnet.outputs.pepSubnetId
    privateLinkServiceId: aiSearch.outputs.searchId
    groupIds: ['searchService']
    serviceName: 'srch'
    vnetId: vnet.outputs.vnetId
    privateDnsZoneName: 'privatelink.search.windows.net'
    tags: tags
  }
}

module pepRedis 'modules/private-link/private-endpoint.bicep' = if (deployPrivateEndpoints) {
  params: {
    prefix: prefix
    environment: environment
    location: location
    subnetId: vnet.outputs.pepSubnetId
    privateLinkServiceId: redis.outputs.redisId
    groupIds: ['redisCache']
    serviceName: 'redis'
    vnetId: vnet.outputs.vnetId
    privateDnsZoneName: 'privatelink.redis.cache.windows.net'
    tags: tags
  }
}

// ============================================================================
// Outputs
// ============================================================================

@description('API Management gateway URL')
output apimGatewayUrl string = apim.outputs.gatewayUrl

@description('App Service default hostname')
output appServiceHostname string = appService.outputs.defaultHostname

@description('App Service principal ID (managed identity)')
output appServicePrincipalId string = appService.outputs.principalId

@description('Azure OpenAI endpoint')
output openAiEndpoint string = openAi.outputs.endpoint

@description('AI Services endpoint')
output aiServicesEndpoint string = aiServices.outputs.endpoint

@description('AI Search endpoint')
output aiSearchEndpoint string = aiSearch.outputs.endpoint

@description('Cosmos DB endpoint')
output cosmosDbEndpoint string = cosmosDb.outputs.endpoint

@description('Storage blob endpoint')
output storageBlobEndpoint string = storage.outputs.primaryBlobEndpoint

@description('Redis hostname')
output redisHostname string = redis.outputs.hostname

@description('Key Vault URI')
output keyVaultUri string = keyVault.outputs.keyVaultUri

@description('Application Insights connection string')
output appInsightsConnectionString string = appInsights.outputs.connectionString

@description('Log Analytics Workspace ID')
output logAnalyticsWorkspaceId string = logAnalytics.outputs.workspaceId
