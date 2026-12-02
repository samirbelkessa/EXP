output "all_mg_ids" {
  description = "Map of all management group IDs."
  value       = module.management_groups.all_mg_ids
}

output "all_mg_names" {
  description = "Map of all management group names."
  value       = module.management_groups.all_mg_names
}

output "all_resource_groups" {
  description = "Flat map of all resource groups with their IDs and names."
  value = merge([
    for sub_key, rgs in module.l01-subscription-vending-v2.resource_groups_by_subscription : {
      for rg_key, rg in rgs : "${sub_key}.${rg_key}" => {
        id       = rg.id
        name     = rg.name
        location = rg.location
      }
    }
  ]...)
}

output "allowed_regions" {
  description = "List of allowed Azure regions."
  value       = var.allowed_regions
}

output "archetype_mg_ids" {
  description = "Map of archetype management group IDs."
  value       = module.management_groups.archetype_mg_ids
}

output "builtin_initiative_ids" {
  description = "Map of built-in initiative IDs used."
  value       = module.policy_definitions.builtin_initiative_ids
}

output "builtin_policy_ids" {
  description = "Map of built-in policy IDs used."
  value       = var.deploy_policy_assignments ? module.policy_assignments[0].mg_assignment_ids : {}
}

output "client_testclient_dev_managed_identity" {
  description = "TestClient Dev User-Assigned Managed Identity details."
  value       = try(module.client_client_dev[0].managed_identity, null)
}

output "common_tags" {
  description = "Common tags for all resources."
  value       = local.common_tags
}

output "connectivity_application_gateway_config" {
  description = "Complete Application Gateway configuration for downstream consumers"
  value = var.enable_application_gateway && var.deploy_connectivity ? {
    id                            = module.application_gateway[0].application_gateway_id
    name                          = module.application_gateway[0].application_gateway_name
    resource_group_name           = try(module.l01-subscription-vending-v2.resource_groups_by_subscription["connectivity"]["network-aue"].name, null)
    public_ip_address             = module.application_gateway[0].new_public_ip_address
    public_ip_id                  = module.application_gateway[0].public_ip_id
    subnet_id                     = "${module.alz_connectivity[0].virtual_network_resource_ids["australiaeast"]}/subnets/ApplicationGatewaySubnet"
    managed_identity_id           = azurerm_user_assigned_identity.appgw[0].id
    managed_identity_principal_id = azurerm_user_assigned_identity.appgw[0].principal_id
    waf_enabled                   = var.enable_waf
  } : null
}

output "connectivity_application_gateway_id" {
  description = "Resource ID of the Application Gateway"
  value       = var.enable_application_gateway && var.deploy_connectivity ? module.application_gateway[0].application_gateway_id : null
}

output "connectivity_application_gateway_name" {
  description = "Name of the Application Gateway"
  value       = var.enable_application_gateway && var.deploy_connectivity ? module.application_gateway[0].application_gateway_name : null
}

output "connectivity_application_gateway_public_ip_address" {
  description = "Public IP address of the Application Gateway"
  value       = var.enable_application_gateway && var.deploy_connectivity ? module.application_gateway[0].new_public_ip_address : null
}

output "connectivity_application_gateway_public_ip_id" {
  description = "Resource ID of the Application Gateway public IP"
  value       = var.enable_application_gateway && var.deploy_connectivity ? module.application_gateway[0].public_ip_id : null
}

output "connectivity_deployment_status" {
  description = "Deployment status of Connectivity components."
  value = {
    hub_vnet_aue         = "deployed"
    hub_vnet_ause        = var.enable_secondary_region ? "deployed" : "skipped"
    firewall_aue         = "deployed"
    firewall_ause        = var.enable_secondary_region ? "deployed" : "skipped"
    bastion_aue          = var.deploy_bastion ? "deployed" : "skipped"
    bastion_ause         = var.enable_secondary_region && var.deploy_bastion ? "deployed" : "skipped"
    vpn_gateway          = var.enable_vpn_gateway ? "deployed" : "skipped"
    expressroute_gateway = var.enable_expressroute_gateway ? "deployed" : "skipped"
    private_dns_zones    = "deployed"
    private_dns_resolver = "deployed"
    application_gateway  = var.enable_application_gateway ? "deployed" : "skipped"
    ddos_protection      = var.enable_ddos_protection ? "deployed" : "skipped (Cloudflare)"
  }
}

output "connectivity_dns_server_private_ip_addresses" {
  description = "Adresses IP privées des serveurs DNS par région"
  value       = try(module.alz_connectivity[0].dns_server_ip_addresses, {})
}

output "connectivity_firewall_policy_ids" {
  description = "Resource IDs des Firewall Policies par région"
  value       = try(module.alz_connectivity[0].firewall_policies, {})
}

output "connectivity_firewall_private_ip_addresses" {
  description = "Adresses IP privées des Azure Firewalls par région"
  value       = try(module.alz_connectivity[0].firewall_private_ip_addresses, {})
}

output "connectivity_firewall_public_ip_addresses" {
  description = "Adresses IP publiques des Azure Firewalls par région"
  value       = try(module.alz_connectivity[0].firewall_public_ip_addresses, {})
}

output "connectivity_firewall_resource_ids" {
  description = "Resource IDs des Azure Firewalls par région"
  value       = try(module.alz_connectivity[0].firewall_resource_ids, {})
}

output "connectivity_firewall_resource_names" {
  description = "Noms des Azure Firewalls par région"
  value       = try(module.alz_connectivity[0].firewall_resource_names, {})
}

output "connectivity_mg_id" {
  description = "ID of the Connectivity management group."
  value       = module.management_groups.connectivity_mg_id
}

output "connectivity_resource_group_ids" {
  description = "Map of connectivity resource group IDs."
  value = try({
    for rg_key, rg in module.l01-subscription-vending-v2.resource_groups_by_subscription["connectivity"] :
    rg_key => rg.id
  }, {})
}

output "connectivity_resource_group_ids_dns" {
  description = "IDs des Resource Groups DNS créés"
  value = merge(
    { australiaeast = try(module.l01-subscription-vending-v2.resource_groups_by_subscription["connectivity"]["dns-aue"].id, null) },
    var.enable_secondary_region ? {
      australiasoutheast = try(module.l01-subscription-vending-v2.resource_groups_by_subscription["connectivity"]["dns-ause"].id, null)
    } : {}
  )
}

output "connectivity_resource_group_ids_network" {
  description = "IDs des Resource Groups Network créés"
  value = merge(
    { australiaeast = try(module.l01-subscription-vending-v2.resource_groups_by_subscription["connectivity"]["network-aue"].id, null) },
    var.enable_secondary_region ? {
      australiasoutheast = try(module.l01-subscription-vending-v2.resource_groups_by_subscription["connectivity"]["network-ause"].id, null)
    } : {}
  )
}

output "connectivity_route_tables_firewall" {
  description = "Route Tables associées au Firewall par région"
  value       = try(module.alz_connectivity[0].route_tables_firewall, {})
}

output "connectivity_route_tables_user_subnets" {
  description = "Route Tables pour les subnets utilisateur par région"
  value       = try(module.alz_connectivity[0].route_tables_user_subnets, {})
}

output "connectivity_spoke_peering_config" {
  description = "Configuration nécessaire pour le peering des Spoke VNets"
  value = merge(
    {
      australiaeast = {
        hub_vnet_id         = try(module.alz_connectivity[0].virtual_network_resource_ids["australiaeast"], null)
        hub_vnet_name       = try(module.alz_connectivity[0].virtual_network_resource_names["australiaeast"], null)
        resource_group_name = try(module.l01-subscription-vending-v2.resource_groups_by_subscription["connectivity"]["network-aue"].name, null)
        firewall_private_ip = try(module.alz_connectivity[0].firewall_private_ip_addresses["australiaeast"], null)
        route_table_id      = try(module.alz_connectivity[0].route_tables_user_subnets["australiaeast"], null)
        dns_server_ip       = try(module.alz_connectivity[0].dns_server_ip_addresses["australiaeast"], null)
      }
    },
    var.enable_secondary_region ? {
      australiasoutheast = {
        hub_vnet_id         = try(module.alz_connectivity[0].virtual_network_resource_ids["australiasoutheast"], null)
        hub_vnet_name       = try(module.alz_connectivity[0].virtual_network_resource_names["australiasoutheast"], null)
        resource_group_name = try(module.l01-subscription-vending-v2.resource_groups_by_subscription["connectivity"]["network-ause"].name, null)
        firewall_private_ip = try(module.alz_connectivity[0].firewall_private_ip_addresses["australiasoutheast"], null)
        route_table_id      = try(module.alz_connectivity[0].route_tables_user_subnets["australiasoutheast"], null)
        dns_server_ip       = try(module.alz_connectivity[0].dns_server_ip_addresses["australiasoutheast"], null)
      }
    } : {}
  )
}

output "connectivity_virtual_network_resource_ids" {
  description = "Resource IDs des Hub VNets par région"
  value       = try(module.alz_connectivity[0].virtual_network_resource_ids, {})
}

output "connectivity_virtual_network_resource_names" {
  description = "Noms des Hub VNets par région"
  value       = try(module.alz_connectivity[0].virtual_network_resource_names, {})
}

output "corp_nonprod_mg_id" {
  description = "ID of the Corp-NonProd management group."
  value       = module.management_groups.corp_nonprod_mg_id
}

output "corp_prod_mg_id" {
  description = "ID of the Corp-Prod management group."
  value       = module.management_groups.corp_prod_mg_id
}

output "custom_landing_zone_mg_ids" {
  description = "Map of custom landing zone management group IDs."
  value       = module.management_groups.custom_landing_zone_mg_ids
}

output "custom_platform_mg_ids" {
  description = "Map of custom platform management group IDs."
  value       = module.management_groups.custom_platform_mg_ids
}

output "decommissioned_mg_id" {
  description = "ID of the Decommissioned management group."
  value       = module.management_groups.decommissioned_mg_id
}

output "existing_subscriptions_placed" {
  description = "Existing subscriptions placed in management groups."
  value       = module.l01-subscription-vending-v2.existing_subscriptions_placed
}

output "flow_logs_storage_account_name" {
  description = "Resolved name of the flow logs storage account (available at plan time)."
  value       = local.tas_flow_logs_storage_name
}

output "hierarchy" {
  description = "Management group hierarchy structure."
  value       = module.management_groups.hierarchy
}

output "identity_mg_id" {
  description = "ID of the Identity management group."
  value       = module.management_groups.identity_mg_id
}

output "landing_zones_mg_id" {
  description = "ID of the Landing Zones management group."
  value       = module.management_groups.landing_zones_mg_id
}

output "m01_log_analytics_id" {
  description = "Resource ID of the Log Analytics workspace."
  value       = try(module.m01_log_analytics[0].id, null)
}

output "m01_log_analytics_monitor_id" {
  description = "Resource ID of the monitoring Log Analytics Workspace."
  value       = try(module.m01_log_analytics_monitor[0].id, null)
}

output "m01_log_analytics_monitor_name" {
  description = "Name of the monitoring LAW."
  value       = try(module.m01_log_analytics_monitor[0].name, null)
}

output "m01_log_analytics_monitor_workspace_id" {
  description = "Workspace ID (GUID) of the monitoring LAW."
  value       = try(module.m01_log_analytics_monitor[0].workspace_id, null)
}

output "m01_log_analytics_name" {
  description = "Name of the Log Analytics workspace."
  value       = try(module.m01_log_analytics[0].name, null)
}

output "m01_log_analytics_primary_key" {
  description = "Primary shared key for the Log Analytics workspace."
  sensitive   = true
  value       = try(module.m01_log_analytics[0].primary_shared_key, null)
}

output "m01_log_analytics_workspace_id" {
  description = "Workspace ID (GUID) of the Log Analytics workspace."
  value       = try(module.m01_log_analytics[0].workspace_id, null)
}

output "m02_automation_account_id" {
  description = "Resource ID of the Automation Account."
  value       = try(module.m02_automation_account[0].id, null)
}

output "m02_automation_account_name" {
  description = "Name of the Automation Account."
  value       = try(module.m02_automation_account[0].name, null)
}

output "m02_automation_principal_id" {
  description = "Principal ID of the Automation Account managed identity."
  value       = try(module.m02_automation_account[0].principal_id, null)
}

output "m03_action_group_ids" {
  description = "Map of action group IDs."
  value       = try(module.m03_action_groups[0].action_group_ids, {})
}

output "m03_critical_action_group_id" {
  description = "Critical action group ID."
  value       = try(module.m03_action_groups[0].critical_action_group_id, null)
}

output "m03_info_action_group_id" {
  description = "Info action group ID."
  value       = try(module.m03_action_groups[0].info_action_group_id, null)
}

output "m03_warning_action_group_id" {
  description = "Warning action group ID."
  value       = try(module.m03_action_groups[0].warning_action_group_id, null)
}

output "m04_all_alert_ids" {
  description = "All alert IDs created by M04."
  value       = try(module.m04_monitor_alerts[0].all_alert_ids, {})
}

output "m04_resource_health_alert_id" {
  description = "Resource Health alert ID."
  value       = try(module.m04_monitor_alerts[0].resource_health_alert_id, null)
}

output "m04_service_health_alert_id" {
  description = "Service Health alert ID."
  value       = try(module.m04_monitor_alerts[0].service_health_alert_id, null)
}

output "m06_maintenance_configuration_ids" {
  description = "Maintenance configuration IDs."
  value       = try(module.m06_update_management[0].maintenance_configuration_ids, {})
}

output "m07_dcr_ids" {
  description = "Map of DCR names to resource IDs (management + security)."
  value = var.deploy_m07_dcr ? merge(
    try(module.m07_data_collection_rules[0].dcr_ids, {}),
    try(module.m07_data_collection_rules_security[0].dcr_ids, {})
  ) : {}
}

output "m07_outputs_for_g03" {
  description = "M07 outputs for G03 Policy Assignments (VM Insights DCR IDs)."
  value       = var.deploy_m07_dcr ? try(module.m07_data_collection_rules[0].outputs_for_g03, {}) : {}
}

output "m08_diagnostics_storage_id" {
  description = "ID of the diagnostics storage account."
  value       = try(module.m08_diagnostics_storage[0].id, null)
}

output "m08_diagnostics_storage_name" {
  description = "Name of the diagnostics storage account."
  value       = try(module.m08_diagnostics_storage[0].name, null)
}

output "m08_diagnostics_storage_primary_blob_endpoint" {
  description = "Primary blob endpoint of the diagnostics storage account."
  value       = try(module.m08_diagnostics_storage[0].primary_blob_endpoint, null)
}

output "management_deployment_status" {
  description = "Deployment status of Management modules."
  value = {
    m01_log_analytics         = var.deploy_m01_log_analytics ? "deployed" : "skipped"
    m01_log_analytics_monitor = var.deploy_m01_log_analytics_monitor ? "deployed" : "skipped"
    m02_automation_account    = local.m02_can_deploy ? "deployed" : "skipped"
    m03_action_groups         = var.deploy_m03_action_groups ? "deployed" : "skipped"
    m04_alerts                = local.m04_can_deploy ? "deployed" : "skipped"
    m06_update_management     = var.deploy_m06_update_management ? "deployed" : "skipped"
    m07_dcr                   = local.m07_can_deploy ? "deployed" : "skipped"
    m08_diagnostics_storage   = var.deploy_m08_diagnostics_storage ? "deployed" : "skipped"
  }
}

output "management_layer_config" {
  description = "Complete Management layer configuration for downstream modules."
  value = {
    log_analytics_id           = try(module.m01_log_analytics[0].id, null)
    log_analytics_workspace_id = try(module.m01_log_analytics[0].workspace_id, null)
    automation_account_id      = try(module.m02_automation_account[0].id, null)
    diagnostics_storage_id     = try(module.m08_diagnostics_storage[0].id, null)
    action_group_ids           = try(module.m03_action_groups[0].action_group_ids, {})
  }
}

output "management_mg_id" {
  description = "ID of the Management management group."
  value       = module.management_groups.management_mg_id
}

output "management_resource_group_ids" {
  description = "Map of management resource group IDs."
  value = try({
    for rg_key, rg in module.l01-subscription-vending-v2.resource_groups_by_subscription["management"] :
    rg_key => rg.id
  }, {})
}

output "online_nonprod_mg_id" {
  description = "ID of the Online-NonProd management group."
  value       = module.management_groups.online_nonprod_mg_id
}

output "online_prod_mg_id" {
  description = "ID of the Online-Prod management group."
  value       = module.management_groups.online_prod_mg_id
}

output "platform_mg_id" {
  description = "ID of the Platform management group."
  value       = module.management_groups.platform_mg_id
}

output "platform_subscription_ids" {
  description = "Platform subscription IDs (management, connectivity, identity)."
  value       = module.l01-subscription-vending-v2.platform_subscription_ids
}

output "policy_assignment_ids" {
  description = "Map of policy assignment IDs."
  value       = var.deploy_policy_assignments ? module.policy_assignments[0].mg_assignment_ids : {}
}

output "policy_definition_ids" {
  description = "Map of custom policy definition IDs."
  value       = module.policy_definitions.policy_definition_ids
}

output "policy_set_definition_ids" {
  description = "Map of policy set (initiative) definition IDs."
  value       = module.policy_set_definitions.all_initiative_ids
}

output "primary_location" {
  description = "Primary Azure region."
  value       = local.primary_location
}

output "resource_groups_by_subscription" {
  description = "Resource groups created by subscription vending, grouped by subscription."
  value       = module.l01-subscription-vending-v2.resource_groups_by_subscription
}

output "root_id" {
  description = "Organization root ID."
  value       = var.root_id
}

output "root_mg_id" {
  description = "ID of the root management group."
  value       = module.management_groups.root_mg_id
}

output "root_mg_name" {
  description = "Name of the root management group."
  value       = module.management_groups.root_mg_name
}

output "root_name" {
  description = "Organization root name."
  value       = var.root_name
}

output "s02_sentinel_enabled_connectors" {
  description = "List of enabled Sentinel data connectors"
  value       = try(module.s02-sentinel-v2[0].enabled_connectors, [])
}

output "s02_sentinel_onboarding_id" {
  description = "Sentinel onboarding resource ID"
  value       = try(module.s02-sentinel-v2[0].sentinel_onboarding_id, null)
}

output "sandbox_mg_id" {
  description = "ID of the Sandbox management group."
  value       = module.management_groups.sandbox_mg_id
}

output "secondary_location" {
  description = "Secondary Azure region for DR."
  value       = var.secondary_location
}

output "security_resource_group_ids" {
  description = "Map of security resource group IDs."
  value = try({
    for rg_key, rg in module.l01-subscription-vending-v2.resource_groups_by_subscription["security"] :
    rg_key => rg.id
  }, {})
}

output "sentinel_entra_id_protection_id" {
  description = "Resource ID of the Entra ID Protection Sentinel data connector (via azapi)"
  value       = try(azapi_resource_action.sentinel_entra_id_protection[0].resource_id, null)
}

output "spoke_computed_names" {
  description = "Map of spoke key → computed names (for debugging)."
  value = {
    test = try(module.client_client_dev[0].computed_names, {})
  }
}

output "spoke_nsg_ids" {
  description = "Map of spoke key → NSG IDs map."
  value = {
    test = try(module.client_client_dev[0].nsg_ids, {})
  }
}

output "spoke_resource_group_names" {
  description = "Map of spoke key → Resource Group name."
  value = {
    test = try(module.client_client_dev[0].resource_group_name, null)
  }
}

output "spoke_subnet_ids" {
  description = "Map of spoke key → subnet IDs map."
  value = {
    test = try(module.client_client_dev[0].subnet_ids, {})
  }
}

output "spoke_vnet_ids" {
  description = "Map of spoke key → VNet resource ID."
  value = {
    test = try(module.client_client_dev[0].vnet_id, null)
  }
}

output "subscription_ids" {
  description = "Map of subscription IDs."
  value       = module.l01-subscription-vending-v2.subscription_ids
}

output "tenant_id" {
  description = "Azure tenant ID."
  value       = local.tenant_id
}

output "tfstate_storage_account_id" {
  description = "ID of the Terraform state storage account."
  value       = try(azurerm_storage_account.tfstate[0].id, null)
}

output "tfstate_storage_account_name" {
  description = "Resolved name of the Terraform state storage account (available at plan time)."
  value       = local.tas_tfstate_storage_name
}

