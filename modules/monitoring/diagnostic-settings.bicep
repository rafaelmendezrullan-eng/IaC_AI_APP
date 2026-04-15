// Diagnostic settings (audit logs) are deployed inline within each resource module.
// Each module accepts an optional 'logAnalyticsWorkspaceId' parameter.
// When provided, the module creates its own diagnostic setting scoped to the resource.
//
// This pattern is required because Bicep extension resources (Microsoft.Insights/diagnosticSettings)
// must be scoped to a concrete resource reference, which can only be done within the same file.
//
// Modules with built-in diagnostic settings:
//   - modules/compute/app-service.bicep          (HTTP, Console, App, Audit, Platform logs)
//   - modules/api-management/apim.bicep          (Gateway logs, WebSocket logs)
//   - modules/ai/ai-services.bicep               (Audit, RequestResponse)
//   - modules/ai/openai.bicep                    (Audit, RequestResponse)
//   - modules/ai/ai-search.bicep                 (OperationLogs)
//   - modules/database/cosmos-db.bicep            (DataPlane, QueryRuntime, ControlPlane)
//   - modules/storage/storage-account.bicep       (StorageRead, StorageWrite, StorageDelete)
//   - modules/cache/redis.bicep                   (ConnectedClientList)
//   - modules/security/key-vault.bicep            (AuditEvent, AzurePolicyEvaluationDetails)
//
// To enable audit logs, pass the Log Analytics Workspace ID to each module from main.bicep.
// Example:
//   module appService 'modules/compute/app-service.bicep' = {
//     params: {
//       logAnalyticsWorkspaceId: logAnalytics.outputs.workspaceId
//       ...
//     }
//   }
