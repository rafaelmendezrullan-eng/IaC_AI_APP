@description('Prefix for resource naming')
param prefix string

@description('Environment name (dev, staging, prod)')
param environment string

@description('Azure region for deployment')
param location string = resourceGroup().location

@description('Name of the Cosmos DB database')
param databaseName string = 'appdb'

@description('Whether to allow public network access')
param publicNetworkAccess bool = true

@description('Tags to apply to all resources')
param tags object = {}

@description('Log Analytics Workspace ID for diagnostic settings')
param logAnalyticsWorkspaceId string = ''

type containerConfigType = {
  @description('Name of the container')
  name: string

  @description('Partition key path (e.g., /id, /tenantId)')
  partitionKeyPath: string

  @description('Default TTL in seconds (-1 = off, 0 = on without default)')
  defaultTtl: int?
}

@description('Container configurations for the database')
param containers containerConfigType[] = [
  {
    name: 'documents'
    partitionKeyPath: '/id'
  }
]

var cosmosDbName = '${prefix}-cosmos-${environment}'

resource cosmosDbAccount 'Microsoft.DocumentDB/databaseAccounts@2024-12-01-preview' = {
  name: cosmosDbName
  location: location
  tags: tags
  kind: 'GlobalDocumentDB'
  identity: {
    type: 'SystemAssigned'
  }
  properties: {
    databaseAccountOfferType: 'Standard'
    consistencyPolicy: {
      defaultConsistencyLevel: 'Session'
    }
    locations: [
      {
        locationName: location
        failoverPriority: 0
        isZoneRedundant: false
      }
    ]
    publicNetworkAccess: publicNetworkAccess ? 'Enabled' : 'Disabled'
    disableLocalAuth: false
  }
}

resource database 'Microsoft.DocumentDB/databaseAccounts/sqlDatabases@2024-12-01-preview' = {
  parent: cosmosDbAccount
  name: databaseName
  properties: {
    resource: {
      id: databaseName
    }
  }
}

resource cosmosContainers 'Microsoft.DocumentDB/databaseAccounts/sqlDatabases/containers@2024-12-01-preview' = [
  for container in containers: {
    parent: database
    name: container.name
    properties: {
      resource: {
        id: container.name
        partitionKey: {
          paths: [
            container.partitionKeyPath
          ]
          kind: 'Hash'
        }
        defaultTtl: container.?defaultTtl ?? -1
      }
    }
  }
]

resource diagnosticSettings 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = if (!empty(logAnalyticsWorkspaceId)) {
  name: '${cosmosDbName}-diag'
  scope: cosmosDbAccount
  properties: {
    workspaceId: logAnalyticsWorkspaceId
    logs: [
      {
        category: 'DataPlaneRequests'
        enabled: true
      }
      {
        category: 'QueryRuntimeStatistics'
        enabled: true
      }
      {
        category: 'ControlPlaneRequests'
        enabled: true
      }
    ]
    metrics: [
      {
        category: 'Requests'
        enabled: true
      }
    ]
  }
}

@description('Resource ID of the Cosmos DB account')
output cosmosDbId string = cosmosDbAccount.id

@description('Endpoint URL of the Cosmos DB account')
output endpoint string = cosmosDbAccount.properties.documentEndpoint

@description('Principal ID of the system-assigned managed identity')
output principalId string = cosmosDbAccount.identity.principalId

@description('Name of the Cosmos DB account')
output cosmosDbName string = cosmosDbAccount.name
