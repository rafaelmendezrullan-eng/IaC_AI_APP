@description('Prefix for resource naming')
param prefix string

@description('Environment name (dev, staging, prod)')
param environment string

@description('Azure region for deployment')
param location string = resourceGroup().location

@description('Purpose suffix for the NSG name (e.g., app, pep, apim)')
param purpose string

@description('Tags to apply to all resources')
param tags object = {}

@description('Security rules to apply')
param securityRules resourceInput<'Microsoft.Network/networkSecurityGroups@2024-05-01'>.properties.securityRules = []

var nsgName = '${prefix}-nsg-${purpose}-${environment}'

resource networkSecurityGroup 'Microsoft.Network/networkSecurityGroups@2024-05-01' = {
  name: nsgName
  location: location
  tags: tags
  properties: {
    securityRules: securityRules
  }
}

@description('Resource ID of the NSG')
output nsgId string = networkSecurityGroup.id

@description('Name of the NSG')
output nsgName string = networkSecurityGroup.name
