@description('Prefix for resource naming')
param prefix string

@description('Environment name (dev, staging, prod)')
param environment string

@description('Azure region for deployment')
param location string = resourceGroup().location

@description('Address space for the virtual network')
param addressPrefix string = '10.0.0.0/16'

@description('Tags to apply to all resources')
param tags object = {}

type subnetConfigType = {
  @description('Name suffix for the subnet (e.g., app, pep, apim)')
  nameSuffix: string

  @description('Address prefix for the subnet')
  addressPrefix: string

  @description('Delegation service name (e.g., Microsoft.Web/serverFarms)')
  delegation: string?

  @description('NSG resource ID to associate')
  nsgId: string?

  @description('Whether to disable private endpoint network policies')
  privateEndpointNetworkPolicies: ('Disabled' | 'Enabled')?
}

@description('Subnet configurations')
param subnets subnetConfigType[] = [
  {
    nameSuffix: 'app'
    addressPrefix: '10.0.1.0/24'
    delegation: 'Microsoft.Web/serverFarms'
    privateEndpointNetworkPolicies: 'Enabled'
  }
  {
    nameSuffix: 'pep'
    addressPrefix: '10.0.2.0/24'
    privateEndpointNetworkPolicies: 'Disabled'
  }
  {
    nameSuffix: 'apim'
    addressPrefix: '10.0.3.0/24'
    privateEndpointNetworkPolicies: 'Enabled'
  }
]

var vnetName = '${prefix}-vnet-${environment}'

resource virtualNetwork 'Microsoft.Network/virtualNetworks@2024-05-01' = {
  name: vnetName
  location: location
  tags: tags
  properties: {
    addressSpace: {
      addressPrefixes: [
        addressPrefix
      ]
    }
    subnets: [
      for subnet in subnets: {
        name: '${prefix}-snet-${subnet.nameSuffix}-${environment}'
        properties: {
          addressPrefix: subnet.addressPrefix
          privateEndpointNetworkPolicies: subnet.?privateEndpointNetworkPolicies ?? 'Enabled'
          delegations: subnet.?delegation != null
            ? [
                {
                  name: 'delegation-${subnet.nameSuffix}'
                  properties: {
                    serviceName: subnet.delegation!
                  }
                }
              ]
            : []
          networkSecurityGroup: subnet.?nsgId != null
            ? {
                id: subnet.nsgId!
              }
            : null
        }
      }
    ]
  }
}

@description('Resource ID of the virtual network')
output vnetId string = virtualNetwork.id

@description('Name of the virtual network')
output vnetName string = virtualNetwork.name

@description('Array of subnet resource IDs')
output subnetIds array = [for (subnet, i) in subnets: virtualNetwork.properties.subnets[i].id]

@description('Subnet ID for the app subnet (first subnet)')
output appSubnetId string = virtualNetwork.properties.subnets[0].id

@description('Subnet ID for the private endpoints subnet (second subnet)')
output pepSubnetId string = virtualNetwork.properties.subnets[1].id

@description('Subnet ID for the APIM subnet (third subnet)')
output apimSubnetId string = virtualNetwork.properties.subnets[2].id
