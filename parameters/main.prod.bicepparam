using '../main.bicep'

param prefix = 'aiapiapp'
param environment = 'prod'
param location = 'eastus'
param tags = {
  Environment: 'prod'
  Project: 'AI-API-Platform'
  ManagedBy: 'Bicep'
}

// Networking
param vnetAddressPrefix = '10.2.0.0/16'
param appSubnetPrefix = '10.2.1.0/24'
param pepSubnetPrefix = '10.2.2.0/24'
param apimSubnetPrefix = '10.2.3.0/24'

// Monitoring
param logRetentionInDays = 365

// Compute
param appServicePlanSku = 'P1v3'
param pythonVersion = '3.12'

// APIM
param apimPublisherName = 'AI API Platform'
param apimPublisherEmail = 'admin@contoso.com'
param apimSkuName = 'Standard'

// AI Services
param openAiModelName = 'gpt-4o'
param openAiModelVersion = '2024-08-06'
param openAiDeploymentCapacity = 50
param aiSearchSku = 'standard'
param aiSearchReplicaCount = 2
param aiSearchPartitionCount = 1

// Database
param cosmosDbDatabaseName = 'appdb'

// Storage
param storageSku = 'Standard_ZRS'
param storageContainerNames = ['data', 'uploads']

// Cache
param redisSku = 'Premium'
param redisFamily = 'P'
param redisCapacity = 1

// Security
param defenderPricingTier = 'Standard'
param deployDefender = true

// Private Link
param deployPrivateEndpoints = true
