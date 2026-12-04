resource "azurerm_sentinel_log_analytics_workspace_onboarding" "this" {
  workspace_id                 = var.log_analytics_workspace_id
  customer_managed_key_enabled = var.customer_managed_key_enabled
}

resource "azurerm_sentinel_data_connector_azure_active_directory" "this" {
  name                       = "AzureActiveDirectory"
  log_analytics_workspace_id = var.log_analytics_workspace_id
  count                      = var.data_connectors.azure_active_directory ? 1 : 0

  depends_on = [
    azurerm_sentinel_log_analytics_workspace_onboarding.this,
  ]
}

resource "azurerm_sentinel_data_connector_azure_security_center" "this" {
  subscription_id            = each.value
  name                       = "AzureSecurityCenter-${each.key}"
  log_analytics_workspace_id = var.log_analytics_workspace_id
  for_each                   = var.data_connectors.defender_for_cloud ? var.defender_for_cloud_subscriptions : {}

  depends_on = [
    time_sleep.wait_for_sentinel_onboarding,
  ]
}

resource "azurerm_sentinel_data_connector_threat_intelligence" "this" {
  name                       = "ThreatIntelligence"
  log_analytics_workspace_id = var.log_analytics_workspace_id
  count                      = var.data_connectors.threat_intelligence ? 1 : 0

  depends_on = [
    azurerm_sentinel_log_analytics_workspace_onboarding.this,
  ]
}

resource "azurerm_sentinel_data_connector_microsoft_cloud_app_security" "this" {
  name                       = "MicrosoftCloudAppSecurity"
  log_analytics_workspace_id = var.log_analytics_workspace_id
  discovery_logs_enabled     = true
  count                      = var.data_connectors.microsoft_cloud_app_security ? 1 : 0
  alerts_enabled             = true

  depends_on = [
    azurerm_sentinel_log_analytics_workspace_onboarding.this,
  ]
}

resource "azurerm_sentinel_data_connector_office_365" "this" {
  teams_enabled              = true
  sharepoint_enabled         = true
  name                       = "Office365"
  log_analytics_workspace_id = var.log_analytics_workspace_id
  exchange_enabled           = true
  count                      = var.data_connectors.office_365 ? 1 : 0

  depends_on = [
    azurerm_sentinel_log_analytics_workspace_onboarding.this,
  ]
}

resource "azurerm_sentinel_data_connector_microsoft_defender_advanced_threat_protection" "this" {
  name                       = "Microsoft365Defender"
  log_analytics_workspace_id = var.log_analytics_workspace_id
  count                      = var.data_connectors.microsoft_365_defender ? 1 : 0

  depends_on = [
    azurerm_sentinel_log_analytics_workspace_onboarding.this,
  ]
}

resource "azurerm_sentinel_data_connector_azure_advanced_threat_protection" "this" {
  name                       = "AzureAdvancedThreatProtection"
  log_analytics_workspace_id = var.log_analytics_workspace_id
  count                      = var.data_connectors.azure_advanced_threat_protection ? 1 : 0

  depends_on = [
    azurerm_sentinel_log_analytics_workspace_onboarding.this,
  ]
}

resource "azurerm_sentinel_data_connector_dynamics_365" "this" {
  name                       = "MicrosoftBusinessApplications"
  log_analytics_workspace_id = var.log_analytics_workspace_id
  count                      = var.data_connectors.microsoft_business_applications ? 1 : 0

  depends_on = [
    azurerm_sentinel_log_analytics_workspace_onboarding.this,
  ]
}

resource "azurerm_sentinel_watchlist" "this" {
  name                       = each.key
  log_analytics_workspace_id = var.log_analytics_workspace_id
  labels                     = each.value.labels
  item_search_key            = each.value.item_search_key
  for_each                   = var.watchlists
  display_name               = each.value.display_name
  description                = each.value.description

  depends_on = [
    azurerm_sentinel_log_analytics_workspace_onboarding.this,
  ]
}

resource "time_sleep" "wait_for_sentinel_onboarding" {
  depends_on = [
    azurerm_sentinel_log_analytics_workspace_onboarding.this,
  ]
  create_duration = "120s"
}

data "azurerm_client_config" "current" {
}

resource "azurerm_storage_account" "cloudflare" {
  tags                            = local.tags
  shared_access_key_enabled       = true
  resource_group_name             = local.cloudflare_rg_name
  name                            = var.cloudflare_ccf.storage_account_name
  min_tls_version                 = "TLS1_2"
  location                        = var.cloudflare_ccf.location
  https_traffic_only_enabled      = true
  count                           = local.cloudflare_enabled ? 1 : 0
  allow_nested_items_to_be_public = false
  account_tier                    = "Standard"
  account_replication_type        = "LRS"

  dynamic "network_rules" {
    for_each = length(var.cloudflare_ccf.storage_allowed_ips) > 0 ? [1] : []
    content {
      default_action = "Deny"
      ip_rules       = var.cloudflare_ccf.storage_allowed_ips
      bypass         = ["AzureServices"]
    }
  }
}

resource "azurerm_storage_container" "cloudflare" {
  storage_account_id    = azurerm_storage_account.cloudflare[0].id
  name                  = var.cloudflare_ccf.blob_container_name
  count                 = local.cloudflare_enabled ? 1 : 0
  container_access_type = "private"
}

resource "azurerm_storage_queue" "cloudflare" {
  storage_account_id = azurerm_storage_account.cloudflare[0].id
  name               = var.cloudflare_ccf.queue_name
  count                = local.cloudflare_enabled ? 1 : 0
}

resource "azurerm_storage_queue" "cloudflare_dlq" {
  storage_account_id = azurerm_storage_account.cloudflare[0].id
  name               = var.cloudflare_ccf.dlq_name
  count                = local.cloudflare_enabled ? 1 : 0
}

resource "azurerm_eventgrid_system_topic" "cloudflare" {
  topic_type             = "Microsoft.Storage.StorageAccounts"
  tags                   = local.tags
  source_arm_resource_id = azurerm_storage_account.cloudflare[0].id
  resource_group_name    = local.cloudflare_rg_name
  name                   = "evgt-${var.cloudflare_ccf.storage_account_name}"
  location               = var.cloudflare_ccf.location
  count                  = local.cloudflare_enabled ? 1 : 0

  identity {
    type = "SystemAssigned"
  }
}

resource "azurerm_role_assignment" "eventgrid_queue_sender" {
  scope                = azurerm_storage_account.cloudflare[0].id
  role_definition_name = "Storage Queue Data Message Sender"
  principal_id         = azurerm_eventgrid_system_topic.cloudflare[0].identity[0].principal_id
  count                = local.cloudflare_enabled ? 1 : 0
}

resource "azurerm_eventgrid_system_topic_event_subscription" "cloudflare" {
  system_topic        = azurerm_eventgrid_system_topic.cloudflare[0].name
  resource_group_name = local.cloudflare_rg_name
  name                = "evgs-cloudflare-blobcreated"
  count               = local.cloudflare_enabled ? 1 : 0

  included_event_types = [
    "Microsoft.Storage.BlobCreated",
  ]

  depends_on = [
    azurerm_role_assignment.eventgrid_queue_sender,
  ]

  delivery_identity {
    type = "SystemAssigned"
  }

  storage_queue_endpoint {
    storage_account_id = azurerm_storage_account.cloudflare[0].id
    queue_name         = azurerm_storage_queue.cloudflare[0].name
  }

  subject_filter {
    subject_begins_with = "/blobServices/default/containers/${var.cloudflare_ccf.blob_container_name}/"
  }
}

resource "azurerm_role_assignment" "sentinel_blob_reader" {
  scope                = azurerm_storage_account.cloudflare[0].id
  role_definition_name = "Storage Blob Data Reader"
  principal_type       = "ServicePrincipal"
  principal_id         = var.cloudflare_ccf.sentinel_sp_object_id
  count                = local.cloudflare_enabled ? 1 : 0
}

resource "azurerm_role_assignment" "sentinel_queue_contributor" {
  scope                = azurerm_storage_account.cloudflare[0].id
  role_definition_name = "Storage Queue Data Contributor"
  principal_type       = "ServicePrincipal"
  principal_id         = var.cloudflare_ccf.sentinel_sp_object_id
  count                = local.cloudflare_enabled ? 1 : 0
}

resource "azurerm_monitor_data_collection_endpoint" "cloudflare" {
  tags                = local.tags
  resource_group_name = var.resource_group_name
  name                = "dce-cloudflare-sentinel"
  location            = var.cloudflare_ccf.location
  count               = local.cloudflare_enabled ? 1 : 0
}

resource "azapi_resource" "cloudflare_table" {
  count     = local.cloudflare_enabled ? 1 : 0
  type      = "Microsoft.OperationalInsights/workspaces/tables@2022-10-01"
  parent_id = var.log_analytics_workspace_id
  name      = "CloudflareV2_CL"
  body = {
    properties = {
      plan            = var.cloudflare_ccf.table_plan
      retentionInDays = var.cloudflare_ccf.table_retention_days
      schema = {
        name    = "CloudflareV2_CL"
        columns = jsondecode(file("${path.module}/cloudflare_table_columns.json"))
      }
    }
  }
}

# Content Hub solution (optional): provides the CloudflareDefinition connector
# definition plus parser, workbook, hunting queries and analytics rule templates.
data "azapi_resource" "cloudflare_workspace" {
  count       = local.cloudflare_solution_enabled ? 1 : 0
  type        = "Microsoft.OperationalInsights/workspaces@2023-09-01"
  resource_id = var.log_analytics_workspace_id
}

data "azapi_resource_list" "cloudflare_solution" {
  count = local.cloudflare_solution_enabled ? 1 : 0

  depends_on = [
    azurerm_sentinel_log_analytics_workspace_onboarding.this,
  ]
  type      = "Microsoft.SecurityInsights/contentProductPackages@2024-09-01"
  parent_id = var.log_analytics_workspace_id
  query_parameters = {
    "$filter" = ["properties/contentId eq '${var.cloudflare_ccf.content_hub_solution_id}'"]
  }
  response_export_values = ["value"]

  lifecycle {
    postcondition {
      condition     = length(self.output.value) > 0
      error_message = "Content Hub solution '${var.cloudflare_ccf.content_hub_solution_id}' was not found in the Sentinel catalog of this workspace."
    }
  }
}

data "azapi_resource" "cloudflare_solution" {
  count                  = local.cloudflare_solution_enabled ? 1 : 0
  type                   = "Microsoft.SecurityInsights/contentProductPackages@2024-09-01"
  parent_id              = var.log_analytics_workspace_id
  name                   = data.azapi_resource_list.cloudflare_solution[0].output.value[0].name
  response_export_values = ["properties.packagedContent", "properties.version"]
}

resource "azapi_resource" "cloudflare_solution" {
  count                     = local.cloudflare_solution_enabled ? 1 : 0
  type                      = "Microsoft.Resources/deployments@2022-09-01"
  schema_validation_enabled = false
  parent_id                 = local.workspace_rg_id
  name                      = "sentinel-solution-cloudflare"
  body = {
    properties = {
      mode     = "Incremental"
      template = data.azapi_resource.cloudflare_solution[0].output.properties.packagedContent
      parameters = {
        workspace = {
          value = local.workspace_name
        }
        "workspace-location" = {
          value = data.azapi_resource.cloudflare_workspace[0].location
        }
      }
    }
  }

  # Installed once; later versions are updated from the Content Hub, so a new
  # catalog version does not show up as a change on every plan.
  lifecycle {
    ignore_changes = [
      body,
    ]
  }
}

# Content Hub solutions (optional list): each one is read from the Sentinel
# catalog and its template deployed on the workspace resource group.
data "azapi_resource" "content_hub_workspace" {
  count       = length(var.content_hub_solutions) > 0 ? 1 : 0
  type        = "Microsoft.OperationalInsights/workspaces@2023-09-01"
  resource_id = var.log_analytics_workspace_id
}

data "azapi_resource_list" "content_hub_solution" {
  for_each = var.content_hub_solutions

  depends_on = [
    azurerm_sentinel_log_analytics_workspace_onboarding.this,
  ]
  type      = "Microsoft.SecurityInsights/contentProductPackages@2024-09-01"
  parent_id = var.log_analytics_workspace_id
  query_parameters = {
    "$filter" = ["properties/contentId eq '${each.value}'"]
  }
  response_export_values = ["value"]

  lifecycle {
    postcondition {
      condition     = length(self.output.value) > 0
      error_message = "Content Hub solution '${each.value}' was not found in the Sentinel catalog of this workspace."
    }
  }
}

data "azapi_resource" "content_hub_solution" {
  for_each               = var.content_hub_solutions
  type                   = "Microsoft.SecurityInsights/contentProductPackages@2024-09-01"
  parent_id              = var.log_analytics_workspace_id
  name                   = data.azapi_resource_list.content_hub_solution[each.key].output.value[0].name
  response_export_values = ["properties.packagedContent", "properties.version"]
}

resource "azapi_resource" "content_hub_solution" {
  for_each                  = var.content_hub_solutions
  type                      = "Microsoft.Resources/deployments@2022-09-01"
  schema_validation_enabled = false
  parent_id                 = local.workspace_rg_id
  name                      = substr(each.value, 0, 64)
  body = {
    properties = {
      mode     = "Incremental"
      template = data.azapi_resource.content_hub_solution[each.key].output.properties.packagedContent
      parameters = {
        workspace = {
          value = local.workspace_name
        }
        "workspace-location" = {
          value = data.azapi_resource.content_hub_workspace[0].location
        }
      }
    }
  }

  # Installed once; later versions are updated from the Content Hub.
  # schema_validation_enabled is ignored so an imported deployment does not
  # show up as a change.
  lifecycle {
    ignore_changes = [
      body,
      schema_validation_enabled,
    ]
  }
}

resource "azapi_resource" "cloudflare_dcr" {
  count = local.cloudflare_enabled ? 1 : 0

  depends_on = [
    azapi_resource.cloudflare_table,
  ]
  type                   = "Microsoft.Insights/dataCollectionRules@2023-03-11"
  tags                   = local.tags
  response_export_values = ["properties.immutableId"]
  parent_id              = "/subscriptions/${local.subscription_id}/resourceGroups/${var.resource_group_name}"
  name                   = "dcr-cloudflare-sentinel"
  location               = var.cloudflare_ccf.location
  body = {
    properties = {
      dataCollectionEndpointId = azurerm_monitor_data_collection_endpoint.cloudflare[0].id
      streamDeclarations       = jsondecode(file("${path.module}/cloudflare_dcr_streams.json"))
      destinations = {
        logAnalytics = [{
          workspaceResourceId = var.log_analytics_workspace_id
          name                = "clv2ws1"
        }]
      }
      dataFlows = [{
        streams      = ["Custom-Cloudflare"]
        destinations = ["clv2ws1"]
        transformKql = file("${path.module}/cloudflare_dcr_transform.kql")
        outputStream = "Custom-CloudflareV2_CL"
      }]
    }
  }
}

resource "azapi_resource" "cloudflare_connector" {
  count = local.cloudflare_enabled ? 1 : 0

  depends_on = [
    azurerm_sentinel_log_analytics_workspace_onboarding.this,
    azurerm_role_assignment.sentinel_blob_reader,
    azurerm_role_assignment.sentinel_queue_contributor,
    azurerm_eventgrid_system_topic_event_subscription.cloudflare,
    azapi_resource.cloudflare_solution,
  ]
  type                      = "Microsoft.SecurityInsights/dataConnectors@2022-12-01-preview"
  schema_validation_enabled = false
  parent_id                 = var.log_analytics_workspace_id
  name                      = "CloudflareUsingBlob"
  ignore_casing             = true
  body = {
    kind = "StorageAccountBlobContainer"
    properties = {
      connectorDefinitionName = "CloudflareDefinition"
      dataType                = "CloudflareV2_CL"
      dcrConfig = {
        dataCollectionEndpoint        = azurerm_monitor_data_collection_endpoint.cloudflare[0].logs_ingestion_endpoint
        dataCollectionRuleImmutableId = azapi_resource.cloudflare_dcr[0].output.properties.immutableId
        streamName                    = "Custom-Cloudflare"
      }
      auth = {
        type = "ServicePrincipal"
      }
      request = {
        QueueUri                        = "https://${azurerm_storage_account.cloudflare[0].name}.queue.core.windows.net/${azurerm_storage_queue.cloudflare[0].name}"
        DlqUri                          = "https://${azurerm_storage_account.cloudflare[0].name}.queue.core.windows.net/${azurerm_storage_queue.cloudflare_dlq[0].name}"
        StorageAccountSubscriptionId    = local.subscription_id
        StorageAccountResourceGroupName = local.cloudflare_rg_name
      }
      response = {
        eventsJsonPaths  = ["$"]
        format           = "json"
        isGzipCompressed = true
      }
    }
  }
}

