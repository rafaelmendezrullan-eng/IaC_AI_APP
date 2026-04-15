@description('Prefix for resource naming')
param prefix string

@description('Environment name (dev, staging, prod)')
param environment string

@description('Azure region for deployment')
param location string = resourceGroup().location

@description('Resource ID of the subnet for the private endpoint')
param subnetId string

@description('Resource ID of the service to connect via private link')
param privateLinkServiceId string

@description('Group IDs for the private link (e.g., "sites", "vault", "Sql", "blob")')
param groupIds string[]

@description('Service name suffix for naming the private endpoint (e.g., "cosmos", "kv", "oai")')
param serviceName string

@description('Resource ID of the VNet for DNS zone linking')
param vnetId string

@description('Private DNS zone name (e.g., privatelink.documents.azure.com)')
param privateDnsZoneName string

@description('Tags to apply to all resources')
param tags object = {}

var privateEndpointName = '${prefix}-pep-${serviceName}-${environment}'

resource privateEndpoint 'Microsoft.Network/privateEndpoints@2024-05-01' = {
  name: privateEndpointName
  location: location
  tags: tags
  properties: {
    subnet: {
      id: subnetId
    }
    privateLinkServiceConnections: [
      {
        name: '${privateEndpointName}-connection'
        properties: {
          privateLinkServiceId: privateLinkServiceId
          groupIds: groupIds
        }
      }
    ]
  }
}

resource privateDnsZone 'Microsoft.Network/privateDnsZones@2024-06-01' = {
  name: privateDnsZoneName
  location: 'global'
  tags: tags
}

resource privateDnsZoneLink 'Microsoft.Network/privateDnsZones/virtualNetworkLinks@2024-06-01' = {
  parent: privateDnsZone
  name: '${privateDnsZoneName}-link'
  location: 'global'
  properties: {
    virtualNetwork: {
      id: vnetId
    }
    registrationEnabled: false
  }
}

resource privateDnsZoneGroup 'Microsoft.Network/privateEndpoints/privateDnsZoneGroups@2024-05-01' = {
  parent: privateEndpoint
  name: 'default'
  properties: {
    privateDnsZoneConfigs: [
      {
        name: 'config'
        properties: {
          privateDnsZoneId: privateDnsZone.id
        }
      }
    ]
  }
}

@description('Resource ID of the private endpoint')
output privateEndpointId string = privateEndpoint.id

@description('Name of the private endpoint')
output privateEndpointName string = privateEndpoint.name
