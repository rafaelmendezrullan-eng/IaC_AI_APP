@description('Prefix for resource naming')
param prefix string

@description('Environment name (dev, staging, prod)')
param environment string

@description('Azure region for deployment')
param location string = resourceGroup().location

@description('Publisher name for APIM')
param publisherName string

@description('Publisher email for APIM')
param publisherEmail string

@description('Default hostname of the backend App Service')
param backendAppServiceHostname string

@description('SKU name for APIM')
@allowed(['Consumption', 'Developer', 'Basic', 'Standard', 'Premium'])
param skuName string = 'Developer'

@description('Tags to apply to all resources')
param tags object = {}

@description('Log Analytics Workspace ID for diagnostic settings')
param logAnalyticsWorkspaceId string = ''

var apimName = '${prefix}-apim-${environment}'
var backendUrl = 'https://${backendAppServiceHostname}'

resource apiManagement 'Microsoft.ApiManagement/service@2024-06-01-preview' = {
  name: apimName
  location: location
  tags: tags
  sku: {
    name: skuName
    capacity: skuName == 'Consumption' ? 0 : 1
  }
  identity: {
    type: 'SystemAssigned'
  }
  properties: {
    publisherName: publisherName
    publisherEmail: publisherEmail
  }
}

// Backend pointing to the App Service
resource backend 'Microsoft.ApiManagement/service/backends@2024-06-01-preview' = {
  parent: apiManagement
  name: 'fastapi-backend'
  properties: {
    url: backendUrl
    protocol: 'http'
    description: 'FastAPI App Service Backend'
    tls: {
      validateCertificateChain: true
      validateCertificateName: true
    }
  }
}

// API definition that proxies to the backend
resource api 'Microsoft.ApiManagement/service/apis@2024-06-01-preview' = {
  parent: apiManagement
  name: 'fastapi-api'
  properties: {
    displayName: 'FastAPI Backend API'
    path: 'api'
    protocols: [
      'https'
    ]
    serviceUrl: backendUrl
    subscriptionRequired: true
    subscriptionKeyParameterNames: {
      header: 'Ocp-Apim-Subscription-Key'
      query: 'subscription-key'
    }
  }
}

// Catch-all operation for proxying requests
resource apiOperation 'Microsoft.ApiManagement/service/apis/operations@2024-06-01-preview' = {
  parent: api
  name: 'proxy-all'
  properties: {
    displayName: 'Proxy All Requests'
    method: '*'
    urlTemplate: '/*'
  }
}

// Policy to forward requests to the backend
resource apiPolicy 'Microsoft.ApiManagement/service/apis/policies@2024-06-01-preview' = {
  parent: api
  name: 'policy'
  properties: {
    format: 'xml'
    value: '''
      <policies>
        <inbound>
          <base />
          <set-backend-service backend-id="fastapi-backend" />
        </inbound>
        <backend>
          <base />
        </backend>
        <outbound>
          <base />
        </outbound>
        <on-error>
          <base />
        </on-error>
      </policies>
    '''
  }
}

resource diagnosticSettings 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = if (!empty(logAnalyticsWorkspaceId)) {
  name: '${apimName}-diag'
  scope: apiManagement
  properties: {
    workspaceId: logAnalyticsWorkspaceId
    logs: [
      {
        category: 'GatewayLogs'
        enabled: true
      }
      {
        category: 'WebSocketConnectionLogs'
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

@description('Resource ID of the API Management instance')
output apimId string = apiManagement.id

@description('Gateway URL of the API Management instance')
output gatewayUrl string = apiManagement.properties.gatewayUrl

@description('Name of the API Management instance')
output apimName string = apiManagement.name

@description('Principal ID of the system-assigned managed identity')
output principalId string = apiManagement.identity.principalId
