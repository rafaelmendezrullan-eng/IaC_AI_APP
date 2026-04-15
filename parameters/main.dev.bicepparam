using '../main.bicep'

param prefix = 'aiapiapp'
param environment = 'dev'
param location = 'eastus'
param tags = {
  Environment: 'dev'
  Project: 'AI-API-Platform'
  ManagedBy: 'Bicep'
}

// Networking
param vnetAddressPrefix = '10.0.0.0/16'
param appSubnetPrefix = '10.0.1.0/24'
param pepSubnetPrefix = '10.0.2.0/24'
param apimSubnetPrefix = '10.0.3.0/24'

// Monitoring
param logRetentionInDays = 30

// Compute
param appServicePlanSku = 'B1'
param pythonVersion = '3.12'

// APIM
param apimPublisherName = 'AI API Platform'
param apimPublisherEmail = 'admin@contoso.com'
param apimSkuName = 'Developer'

// AI Services
param openAiModelName = 'gpt-4o'
param openAiModelVersion = '2024-08-06'
param openAiDeploymentCapacity = 10
param aiSearchSku = 'free'
param aiSearchReplicaCount = 1
param aiSearchPartitionCount = 1

// Database
param cosmosDbDatabaseName = 'appdb'

// Storage
param storageSku = 'Standard_LRS'
param storageContainerNames = ['data', 'uploads']

// Cache
param redisSku = 'Basic'
param redisFamily = 'C'
param redisCapacity = 0

// Security
param defenderPricingTier = 'Free'
param deployDefender = false

// Private Link (disabled for dev to reduce cost)
param deployPrivateEndpoints = false
