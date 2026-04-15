@description('Prefix for resource naming')
param prefix string

@description('Environment name (dev, staging, prod)')
param environment string

@description('Azure region for deployment')
param location string = resourceGroup().location

@description('Resource ID of the Log Analytics Workspace to link to')
param logAnalyticsWorkspaceId string

@description('Tags to apply to all resources')
param tags object = {}

var appInsightsName = '${prefix}-appi-${environment}'

resource applicationInsights 'Microsoft.Insights/components@2020-02-02' = {
  name: appInsightsName
  location: location
  tags: tags
  kind: 'web'
  properties: {
    Application_Type: 'web'
    WorkspaceResourceId: logAnalyticsWorkspaceId
  }
}

@description('Resource ID of Application Insights')
output appInsightsId string = applicationInsights.id

@description('Instrumentation key for Application Insights')
output instrumentationKey string = applicationInsights.properties.InstrumentationKey

@description('Connection string for Application Insights')
output connectionString string = applicationInsights.properties.ConnectionString
