using '../main.bicep'

param prefix = 'aiapiapp'
param environment = 'staging'
param location = 'eastus'
param tags = {
  Environment: 'staging'
  Project: 'AI-API-Platform'
  ManagedBy: 'Bicep'
}

// Networking
param vnetAddressPrefix = '10.1.0.0/16'
param appSubnetPrefix = '10.1.1.0/24'
param pepSubnetPrefix = '10.1.2.0/24'
param apimSubnetPrefix = '10.1.3.0/24'

// Monitoring
param logRetentionInDays = 60

// Compute
param appServicePlanSku = 'S1'
param pythonVersion = '3.12'

// APIM
param apimPublisherName = 'AI API Platform'
param apimPublisherEmail = 'admin@contoso.com'
param apimSkuName = 'Developer'

// AI Services
param openAiModelName = 'gpt-4o'
param openAiModelVersion = '2024-08-06'
param openAiDeploymentCapacity = 20
param aiSearchSku = 'basic'
param aiSearchReplicaCount = 1
param aiSearchPartitionCount = 1

// Database
param cosmosDbDatabaseName = 'appdb'

// Storage
param storageSku = 'Standard_GRS'
param storageContainerNames = ['data', 'uploads']

// Cache
param redisSku = 'Standard'
param redisFamily = 'C'
param redisCapacity = 1

// Security
param defenderPricingTier = 'Standard'
param deployDefender = true

// Private Link
param deployPrivateEndpoints = true
