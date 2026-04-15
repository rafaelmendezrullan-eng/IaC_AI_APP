@description('Prefix for resource naming')
param prefix string

@description('Environment name (dev, staging, prod)')
param environment string

@description('Azure region for deployment')
param location string = resourceGroup().location

@description('Log retention in days')
@minValue(30)
@maxValue(730)
param retentionInDays int = 30

@description('SKU for the Log Analytics Workspace')
@allowed(['Free', 'PerGB2018', 'Standalone'])
param skuName string = 'PerGB2018'

@description('Tags to apply to all resources')
param tags object = {}

var workspaceName = '${prefix}-log-${environment}'

resource logAnalyticsWorkspace 'Microsoft.OperationalInsights/workspaces@2023-09-01' = {
  name: workspaceName
  location: location
  tags: tags
  properties: {
    sku: {
      name: skuName
    }
    retentionInDays: retentionInDays
  }
}

@description('Resource ID of the Log Analytics Workspace')
output workspaceId string = logAnalyticsWorkspace.id

@description('Name of the Log Analytics Workspace')
output workspaceName string = logAnalyticsWorkspace.name

@description('Customer ID (workspace ID GUID) of the Log Analytics Workspace')
output customerId string = logAnalyticsWorkspace.properties.customerId
