locals {
  all_defender_pricing = {
    for pair in flatten([
      for sub_key, sub_id in local.remediation_subscriptions : [
        for plan_key, plan_info in local.defender_plan_pricing : {
          key           = "${sub_key}-${plan_key}"
          sub_id        = sub_id
          plan_key      = plan_key
          resource_type = plan_info.resource_type
          subplan       = plan_info.subplan
          extensions    = plan_info.extensions
        }
      ] if !contains(local.brownfield_skip_defender_subs, sub_id)
    ]) : pair.key => pair
  }

  all_diagnostics_config = merge(
    # === CONNECTIVITY - Australia East (Storage archival only) ===
    # LAW logs are handled by built-in initiative "setByPolicy-LogAnalytics"
    var.deploy_connectivity_diagnostics ? {
      firewall_aue = {
        target_resource_id = try(module.alz_connectivity[0].firewall_resource_ids["australiaeast"], "")
        name               = "diag-firewall-${var.default_location}"
        log_categories     = ["AzureFirewallApplicationRule", "AzureFirewallNetworkRule", "AzureFirewallDnsProxy", "AZFWThreatIntel"]
        metric_categories  = ["AllMetrics"]
        storage_account_id = null
        scope              = "connectivity"
      }
      vnet_hub_aue = {
        target_resource_id = try(module.alz_connectivity[0].virtual_network_resource_ids["australiaeast"], "")
        name               = "diag-vnet-hub-${var.default_location}"
        log_categories     = ["VMProtectionAlerts"]
        metric_categories  = ["AllMetrics"]
        storage_account_id = null
        scope              = "connectivity"
      }
      bastion_aue = {
        target_resource_id = try(module.alz_connectivity[0].bastion_host_resource_ids["australiaeast"], "")
        name               = "diag-bastion-${var.default_location}"
        log_categories     = ["BastionAuditLogs"]
        metric_categories  = ["AllMetrics"]
        storage_account_id = local.diag_storage_aue
        scope              = "connectivity"
      }

    } : {},
    # === CONNECTIVITY - Australia Southeast (conditional on secondary region) ===
    var.deploy_connectivity_diagnostics && var.enable_secondary_region ? {
      firewall_ase = {
        target_resource_id = try(module.alz_connectivity[0].firewall_resource_ids["australiasoutheast"], "")
        name               = "diag-firewall-${var.secondary_location}"
        log_categories     = ["AzureFirewallApplicationRule", "AzureFirewallNetworkRule", "AzureFirewallDnsProxy", "AZFWThreatIntel"]
        metric_categories  = ["AllMetrics"]
        storage_account_id = null
        scope              = "connectivity"
      }
      vnet_hub_ase = {
        target_resource_id = try(module.alz_connectivity[0].virtual_network_resource_ids["australiasoutheast"], "")
        name               = "diag-vnet-hub-${var.secondary_location}"
        log_categories     = ["VMProtectionAlerts"]
        metric_categories  = ["AllMetrics"]
        storage_account_id = local.diag_storage_ase
        scope              = "connectivity"
      }
      /*bastion_ase = {
        target_resource_id = try(module.alz_connectivity[0].bastion_host_resource_ids["australiasoutheast"], "")
        name               = "diag-bastion-${var.secondary_location}"
        log_categories     = ["BastionAuditLogs"]
        metric_categories  = ["AllMetrics"]
        storage_account_id = local.diag_storage_ase
        scope              = "connectivity"
      }*/
    } : {}
  )

  all_existing_subscriptions = merge(
    { for k, v in var.existing_subscriptions : k => v
      if !(k == "connectivity" && !var.deploy_connectivity)
    },
    var.deploy_spokes ? {
      for key, sub_id in var.spoke_subscription_ids :
      "client-${key}" => {
        subscription_id = sub_id
        archetype       = try(var.spokes[key].environment, "") == "Production" ? "corp_prod" : "corp_nonprod"
      }
    } : {},
    {
      for key, sub in var.brownfield_spoke_subscription_ids :
      "brownfield-${key}" => {
        subscription_id = sub.subscription_id
        archetype       = sub.archetype
      }
    }
  )

  all_mg_ids = module.management_groups.all_mg_ids

  all_remediation_subs = merge(
    merge(
      {
        management = var.existing_subscriptions["management"].subscription_id
        identity   = var.existing_subscriptions["identity"].subscription_id
        security   = var.existing_subscriptions["security"].subscription_id
      },
      var.deploy_connectivity ? {
        connectivity = var.existing_subscriptions["connectivity"].subscription_id
      } : {}
    ),
    var.deploy_spokes ? {
      for key, sub_id in var.spoke_subscription_ids :
      "client-${key}" => sub_id
      if lookup(var.spokes, key, null) != null && try(var.spokes[key].enabled, true)
    } : {},
    {
      for key, sub in var.brownfield_spoke_subscription_ids :
      "brownfield-${key}" => sub.subscription_id
    }
  )

  ama_dcr_policy_assignments = var.deploy_m07_dcr && var.deploy_ama_dcr_policies ? {
    "arc-win-dcr-custom" = {
      management_group_id  = module.management_groups.root_mg_id
      policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/c24c537f-2516-4c2f-aac5-2cd26baa3d26"
      display_name         = "Configure Windows Arc - DCR Security Event Custom"
      description          = "Associates Windows Arc machines with Security Events Custom DCR."
      enforce              = true
      identity_type        = "SystemAssigned"
      location             = var.default_location
      parameters = jsonencode({
        dcrResourceId = {
          value = module.m07_data_collection_rules_security[0].dcr_ids["${local.security_dcr_name_prefix}-WindowSecurityEvents-Custom"]
        }
      })
    }
    "arc-win-dcr-common" = {
      management_group_id  = module.management_groups.root_mg_id
      policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/c24c537f-2516-4c2f-aac5-2cd26baa3d26"
      display_name         = "Configure Windows Arc - DCR Security Event Common"
      description          = "Associates Windows Arc machines with Security Events Common DCR."
      enforce              = true
      identity_type        = "SystemAssigned"
      location             = var.default_location
      parameters = jsonencode({
        dcrResourceId = {
          value = module.m07_data_collection_rules_security[0].dcr_ids["${local.security_dcr_name_prefix}-windowsSecurityEvents"]
        }
      })
    }
    "arc-linux-dcr-syslog" = {
      management_group_id  = module.management_groups.root_mg_id
      policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/d5c37ce1-5f52-4523-b949-f19bf945b73a"
      display_name         = "Configure Linux Arc - DCR Syslog"
      description          = "Associates Linux Arc machines with Syslog DCR."
      enforce              = true
      identity_type        = "SystemAssigned"
      location             = var.default_location
      parameters = jsonencode({
        dcrResourceId = {
          value = module.m07_data_collection_rules_security[0].dcr_ids["${local.security_dcr_name_prefix}-linux"]
        }
      })
    }
    "arc-win-ama-agent" = {
      management_group_id  = module.management_groups.root_mg_id
      policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/94f686d6-9a24-4e19-91f1-de937dc171a4"
      display_name         = "Configure Windows Arc - Azure Monitor Agent"
      description          = "Deploys AMA extension on Windows Arc-enabled machines."
      enforce              = true
      identity_type        = "SystemAssigned"
      location             = var.default_location
      parameters           = null
    }
  } : {}

  appgw_lock = var.connectivity_environment == "Production" ? {
    kind = "CanNotDelete"
    name = "lock-${var.application_gateway_name}"
  } : null

  assignment_ids = try(module.policy_assignments[0].mg_assignment_ids, {})

  bastion_subnet_prefix = var.hub_subnets_aue.bastion_subnet

  brownfield_skip_defender_subs = toset([
    for k, v in var.brownfield_spoke_subscription_ids :
    v.subscription_id
    if v.skip_defender
  ])

  caf_management_groups = {
    root           = local.root_mg_id
    platform       = local.platform_mg_id
    connectivity   = local.connectivity_mg_id
    identity       = local.identity_mg_id
    management     = local.management_mg_id
    landing_zones  = local.landing_zones_mg_id
    online_prod    = local.online_prod_mg_id
    online_nonprod = local.online_nonprod_mg_id
    corp_prod      = local.corp_prod_mg_id
    corp_nonprod   = local.corp_nonprod_mg_id
    sandbox        = local.sandbox_mg_id
    decommissioned = local.decommissioned_mg_id
  }

  common_tags = {
    Environment = "Platform"
    Project     = var.root_name
  }

  connectivity_all_avm_dns_zone_keys = [
    "azure_acr_registry",
    "azure_ai_cog_svcs",
    "azure_ai_oai",
    "azure_ai_services",
    "azure_aks_mgmt",
    "azure_api_management",
    "azure_app_configuration",
    "azure_app_service",
    "azure_arc_guest_configuration",
    "azure_arc_hybrid_compute",
    "azure_arc_kubernetes",
    "azure_attestation",
    "azure_automation",
    "azure_avd_feed_mgmt",
    "azure_avd_global",
    "azure_backup",
    "azure_batch",
    "azure_bot_svc_bot",
    "azure_bot_svc_token",
    "azure_container_apps",
    "azure_cosmos_db_analytical",
    "azure_cosmos_db_cassandra",
    "azure_cosmos_db_gremlin",
    "azure_cosmos_db_mongo",
    "azure_cosmos_db_mongo_vcore",
    "azure_cosmos_db_postgres",
    "azure_cosmos_db_sql",
    "azure_cosmos_db_table",
    "azure_data_explorer",
    "azure_data_factory",
    "azure_data_factory_portal",
    "azure_data_lake_gen2",
    "azure_databricks_ui_api",
    "azure_digital_twins",
    "azure_event_grid",
    "azure_event_grid_mqtt",
    "azure_fabric",
    "azure_file_sync",
    "azure_grafana",
    "azure_hdinsight",
    "azure_healthcare",
    "azure_healthcare_dicom",
    "azure_iot_central",
    "azure_iot_hub",
    "azure_iot_hub_provisioning",
    "azure_iot_hub_update",
    "azure_key_vault",
    "azure_log_analytics",
    "azure_log_analytics_data",
    "azure_managed_hsm",
    "azure_managed_prometheus",
    "azure_managed_redis",
    "azure_maria_db_server",
    "azure_media_services_delivery",
    "azure_migration_service",
    "azure_ml",
    "azure_ml_notebooks",
    "azure_monitor",
    "azure_monitor_agent",
    "azure_mysql_db_server",
    "azure_postgres_sql_server",
    "azure_power_bi_dedicated",
    "azure_power_bi_power_query",
    "azure_power_bi_tenant_analysis",
    "azure_purview_account",
    "azure_purview_service",
    "azure_purview_studio",
    "azure_redis_cache",
    "azure_redis_enterprise",
    "azure_search",
    "azure_service_hub",
    "azure_signalr_service",
    "azure_site_recovery",
    "azure_sql_server",
    "azure_static_web_apps",
    "azure_static_web_apps_partitioned",
    "azure_storage_blob",
    "azure_storage_file",
    "azure_storage_queue",
    "azure_storage_table",
    "azure_storage_web",
    "azure_synapse",
    "azure_synapse_dev",
    "azure_synapse_sql",
    "azure_web_pubsub",
  ]

  connectivity_appgw_ssl_policy = {
    policy_type          = var.application_gateway_ssl_policy.policy_type
    policy_name          = var.application_gateway_ssl_policy.policy_type == "Predefined" ? "AppGwSslPolicy20220101S" : null
    min_protocol_version = var.application_gateway_ssl_policy.min_protocol_version
    cipher_suites        = var.application_gateway_ssl_policy.policy_type != "Predefined" ? var.application_gateway_ssl_policy.cipher_suites : null
    disabled_protocols   = null
  }

  connectivity_avm_dns_rg = local.tas_custom_rg_names["connectivity.dns-aue"]

  connectivity_base_tags = merge(
    local.common_tags,
    {
      Layer       = "Connectivity"
      Environment = var.connectivity_environment
      CostCenter  = var.connectivity_cost_center
      Owner       = var.connectivity_owner
      Project     = var.connectivity_project_name
      ManagedBy   = "Terraform"
      Module      = "avm-res-resources-resourcegroup"
      NetworkType = "Platform"
    }
  )

  connectivity_custom_subnets_aue = merge(
    # ── Bastion subnet (conditional) ───────────────────────────────────────────
    var.deploy_connectivity && var.deploy_bastion ? {
      bastion = {
        name             = "AzureBastionSubnet"
        address_prefixes = [var.hub_subnets_aue.bastion_subnet]
        route_table = {
          assign_generated_route_table = false
        }
        network_security_group = {
          id = module.bastion_nsg_aue[0].nsg_id
        }
      }
    } : {},
    # ── Always-on subnets ──────────────────────────────────────────────────────
    {
      snet-hub-appgw = {
        name             = "AppGatewaySubnet"
        address_prefixes = [var.hub_subnets_aue.appgateway_subnet]
      }
    },
    # ── Conditional subnets ────────────────────────────────────────────────────
    var.enable_dns_resolver ? {
      dns_resolver = {
        name             = "DNS_Resolvers_inbound"
        address_prefixes = [var.hub_subnets_aue.dns_resolver_inbound_subnet]
        delegations = [{
          name = "Microsoft.Network.dnsResolvers"
          service_delegation = {
            name = "Microsoft.Network/dnsResolvers"
          }
        }]
      }
      DNS_Resolvers_outbound = {
        name             = "DNS_Resolvers_outbound"
        address_prefixes = [var.hub_subnets_aue.dns_resolver_outbound_subnet]
        delegations = [{
          name = "Microsoft.Network.dnsResolvers"
          service_delegation = {
            name = "Microsoft.Network/dnsResolvers"
          }
        }]
      }
    } : {},
    var.enable_appgw_expansion_subnet ? {
      snet-hub-appgw-exp = {
        name             = "AppGatewaySubnet-Expansion"
        address_prefixes = [var.hub_subnets_aue.appgateway_expansion_subnet]
      }
    } : {},
    var.enable_fw_management_subnet ? {
      snet-hub-fwmgmt = {
        name             = "AzureFirewallManagementSubnet"
        address_prefixes = [var.hub_subnets_aue.firewall_management_subnet]
        route_table = {
          assign_generated_route_table = false
          id                           = azurerm_route_table.fw_mgmt_aue[0].id
        }
      }
    } : {},
    var.enable_route_server_subnet ? {
      snet-hub-routeserver = {
        name             = "RouteServerSubnet"
        address_prefixes = [var.hub_subnets_aue.route_server_subnet]
      }
    } : {},
    var.enable_private_link_endpoints_subnet ? {
      snet-hub-pe = {
        name                                          = "PrivateLinkEndpoints"
        address_prefixes                              = [var.hub_subnets_aue.private_link_endpoints_subnet]
        private_endpoint_network_policies_enabled     = false
        private_link_service_network_policies_enabled = false
      }
    } : {},
    var.enable_platform_management_subnet ? {
      snet-hub-mgmt = {
        name             = "Platform-Management"
        address_prefixes = [var.hub_subnets_aue.platform_management_subnet]
      }
    } : {},
  )

  connectivity_custom_subnets_ause = {
    snet-hub-mgmt = {
      name             = "snet-hub-mgmt"
      address_prefixes = [var.hub_subnets_ause.management_subnet]
    }
    snet-hub-pe = {
      name                                          = "snet-hub-pe"
      address_prefixes                              = [var.hub_subnets_ause.private_endpoints_subnet]
      private_endpoint_network_policies_enabled     = false
      private_link_service_network_policies_enabled = false
    }
  }

  connectivity_default_tags = {
    Environment = "Production"
    CostCenter  = "Platform-Network"
    Owner       = "Network-Team"
    Application = "Hub-Network"
    ManagedBy   = "Terraform"
    Module      = "avm-ptn-alz-sub-vending"
  }

  connectivity_diagnostics = {
    for k, v in local.all_diagnostics_config : k => v if v.scope == "connectivity"
  }

  connectivity_dns_forwarding_rules = {
    for zone_key, zone in var.dns_forward_zones : zone_key => {
      domain_name              = zone.domain_name
      destination_ip_addresses = zone.destination_ip_addresses
      enabled                  = true
    }
  }

  connectivity_has_log_analytics = local.connectivity_log_analytics_id != null && local.connectivity_log_analytics_id != ""

  connectivity_log_analytics_id = try(module.m01_log_analytics[0].id, null)

  connectivity_log_analytics_name = try(module.m01_log_analytics[0].name, null)

  connectivity_log_analytics_workspace_id = try(module.m01_log_analytics[0].workspace_id, null)

  connectivity_mg_id = module.management_groups.connectivity_mg_id

  connectivity_naming = {
    # Australia East (Primary) - TAS Standard via F02
    firewall_policy_global = module.naming_fwpol_global.firewall_policy.name
    hub_vnet_aue           = local.tas_naming_connectivity_aue.hub_vnet
    firewall_aue           = module.naming_fw_aue.firewall.name
    firewall_policy_aue    = module.naming_fwpol_aue.firewall_policy.name
    bastion_aue            = local.tas_naming_connectivity_aue.bastion
    vpn_gateway_aue        = local.tas_naming_connectivity_aue.vpn_gateway
    er_gateway_aue         = local.tas_naming_connectivity_aue.er_gateway
    dns_resolver_aue       = local.tas_naming_connectivity_aue.dns_resolver
    route_table_aue        = local.tas_naming_connectivity_aue.route_table

    # Australia Southeast (DR) - TAS Standard via F02
    hub_vnet_ause        = local.tas_naming_connectivity_ase.hub_vnet
    firewall_ause        = module.naming_fw_ause.firewall.name
    firewall_policy_ause = module.naming_fwpol_ause.firewall_policy.name
    bastion_ause         = local.tas_naming_connectivity_ase.bastion
    vpn_gateway_ause     = local.tas_naming_connectivity_ase.vpn_gateway
    er_gateway_ause      = local.tas_naming_connectivity_ase.er_gateway
    dns_resolver_ause    = local.tas_naming_connectivity_ase.dns_resolver
    route_table_ause     = local.tas_naming_connectivity_ase.route_table
  }

  connectivity_private_dns_zones_excluded = [
    for key in local.connectivity_all_avm_dns_zone_keys : key
    if !contains(local.connectivity_private_dns_zones_needed, key)
  ]

  connectivity_private_dns_zones_needed = [
    "azure_sql_server",    # privatelink.database.windows.net - Azure SQL
    "azure_storage_blob",  # privatelink.blob.core.windows.net - Storage (Blob)
    "azure_storage_file",  # privatelink.file.core.windows.net - Storage (Files)
    "azure_storage_queue", # privatelink.queue.core.windows.net - Storage (Queue)
    "azure_storage_table", # privatelink.table.core.windows.net - Storage (Table)
    "azure_key_vault",     # privatelink.vaultcore.azure.net - Key Vault
    "azure_service_hub",   # privatelink.servicebus.windows.net - Service Bus
    "azure_event_grid",    # privatelink.eventgrid.azure.net - Event Grid
    "azure_fabric",        # privatelink.fabric.microsoft.com - Microsoft Fabric
    "azure_site_recovery", # privatelink.siterecovery.windowsazure.com - ASR PE
  ]

  connectivity_rgs_config = {
    for key, rg in var.connectivity_resource_groups : key => {
      name     = "rg-${var.root_id}-${replace(key, ".", "-")}-${local.location_abbrev[coalesce(rg.location, var.default_location)]}-001"
      location = coalesce(rg.location, var.default_location)
      tags = merge(
        local.connectivity_base_tags,
        { Purpose = lookup(local.rg_purpose_map, split(".", key)[1], key) },
        rg.tags
      )
    }
  }

  connectivity_subscription_id = var.existing_subscriptions["connectivity"].subscription_id

  connectivity_subscription_id_resolved = var.existing_subscriptions["connectivity"].subscription_id

  connectivity_tags = merge(
    local.common_tags,
    {
      Layer       = "Connectivity"
      Environment = var.connectivity_environment
      Project     = var.connectivity_project_name
      Owner       = var.connectivity_owner
      CostCenter  = var.connectivity_cost_center
      ManagedBy   = "Terraform"
      Module      = "avm-ptn-alz-connectivity-hub-and-spoke-vnet"
    },
    var.connectivity_tags
  )

  connectivity_vpn_local_network_gateways = {
    for k in keys(var.vpn_connections) : k => {
      name            = "lgw-${k}"
      gateway_address = var.vpn_connections[k].gateway_address
      address_space   = var.vpn_connections[k].address_space
      bgp_settings = var.vpn_connections[k].bgp_enabled ? {
        asn                 = var.vpn_connections[k].bgp_asn
        bgp_peering_address = var.vpn_connections[k].bgp_peering_address
        peer_weight         = 0
      } : null
      connection = {
        name       = "cn-${k}"
        type       = "IPsec"
        enable_bgp = var.vpn_connections[k].bgp_enabled
        shared_key = var.vpn_connections[k].shared_key
        ipsec_policy = var.vpn_connections[k].ipsec_policy != null ? {
          dh_group         = var.vpn_connections[k].ipsec_policy.dh_group
          ike_encryption   = var.vpn_connections[k].ipsec_policy.ike_encryption
          ike_integrity    = var.vpn_connections[k].ipsec_policy.ike_integrity
          ipsec_encryption = var.vpn_connections[k].ipsec_policy.ipsec_encryption
          ipsec_integrity  = var.vpn_connections[k].ipsec_policy.ipsec_integrity
          pfs_group        = var.vpn_connections[k].ipsec_policy.pfs_group
          sa_datasize      = 102400000
          sa_lifetime      = 27000
        } : null
      }
    }
  }

  connectivity_waf_configuration = var.enable_waf && var.application_gateway_sku.tier == "WAF_v2" ? {
    enabled                  = true
    firewall_mode            = var.waf_mode
    rule_set_type            = "OWASP"
    rule_set_version         = var.waf_rule_set_version
    file_upload_limit_mb     = 100
    max_request_body_size_kb = 128
    request_body_check       = true
  } : null

  corp_nonprod_mg_id = module.management_groups.corp_nonprod_mg_id

  corp_prod_mg_id = module.management_groups.corp_prod_mg_id

  decommissioned_mg_id = module.management_groups.decommissioned_mg_id

  default_tags = {
    ManagedBy = "Terraform"
    Module    = "orchestrator-lz"
  }

  defender_assignment_ids = {
    for key in local.defender_plan_keys :
    key => "${module.management_groups.root_mg_id}/providers/Microsoft.Authorization/policyAssignments/enable-def-${key}"
  }

  defender_batch_1_plans = ["storage", "servers", "cspm"]

  defender_batch_2_plans = ["keyvault", "arm", "cosmosdb"]

  defender_batch_3_plans = ["sqldb", "sqlvm", "containers"]

  defender_batch_4_plans = ["appsvc", "ossdb"]

  defender_batch_5_plans = ["api", "ai"]

  defender_plan_keys = [
    "storage", "servers", "cspm", "keyvault", "arm", "cosmosdb",
    "sqldb", "sqlvm", "containers", "appsvc", "ossdb", "api", "ai"
  ]

  defender_plan_pricing = {
    cspm = { resource_type = "CloudPosture", subplan = null, extensions = [] }
    servers = {
      resource_type = "VirtualMachines"
      subplan       = "P2"
      extensions = [
        {
          name      = "AgentlessVmScanning"
          isEnabled = "True"
          additionalExtensionProperties = {
            ExclusionTags = "[]"
          }
        },
        {
          name      = "FileIntegrityMonitoring"
          isEnabled = "True"
          additionalExtensionProperties = {
            DefinedWorkspaceId = try(module.m01_log_analytics[0].id, "")
            FIMDetectionType   = "Both"
            Rules              = local.fim_recommended_rules
          }
        },
      ]
    }
    appsvc     = { resource_type = "AppServices", subplan = null, extensions = [] }
    storage    = { resource_type = "StorageAccounts", subplan = "DefenderForStorageV2", extensions = [] }
    containers = { resource_type = "Containers", subplan = null, extensions = [] }
    keyvault   = { resource_type = "KeyVaults", subplan = null, extensions = [] }
    arm        = { resource_type = "Arm", subplan = null, extensions = [] }
    sqldb      = { resource_type = "SqlServers", subplan = null, extensions = [] }
    sqlvm      = { resource_type = "SqlServerVirtualMachines", subplan = null, extensions = [] }
    ossdb      = { resource_type = "OpenSourceRelationalDatabases", subplan = null, extensions = [] }
    cosmosdb   = { resource_type = "CosmosDbs", subplan = null, extensions = [] }
    api        = { resource_type = "Api", subplan = "P1", extensions = [] }
    ai         = { resource_type = "AI", subplan = null, extensions = [] }
  }

  defender_remediation_batch_1 = {
    for k, v in local.defender_remediation_tasks : k => v
    if contains(local.defender_batch_1_plans, v.plan_key)
  }

  defender_remediation_batch_2 = {
    for k, v in local.defender_remediation_tasks : k => v
    if contains(local.defender_batch_2_plans, v.plan_key)
  }

  defender_remediation_batch_3 = {
    for k, v in local.defender_remediation_tasks : k => v
    if contains(local.defender_batch_3_plans, v.plan_key)
  }

  defender_remediation_batch_4 = {
    for k, v in local.defender_remediation_tasks : k => v
    if contains(local.defender_batch_4_plans, v.plan_key)
  }

  defender_remediation_batch_5 = {
    for k, v in local.defender_remediation_tasks : k => v
    if contains(local.defender_batch_5_plans, v.plan_key)
  }

  defender_remediation_tasks = {
    for pair in flatten([
      for sub_key, sub_id in local.remediation_subscriptions : [
        for plan_key in local.defender_plan_keys : {
          key      = "${sub_key}-def-${plan_key}"
          sub_id   = sub_id
          plan_key = plan_key
        }
      ] if !startswith(sub_key, "brownfield-")
    ]) : pair.key => pair
  }

  diag_policy_references = {
    route_table = "RouteTablesDiagnosticSettingsToWorkspace"
    pip         = "PublicIpAddressesDiagnosticSettingsToWorkspace"
    bastion     = "BastionHostsDiagnosticSettingsToWorkspace"
    law         = "LogAnalyticsWorkspacesDiagnosticSettingsToWorkspace"
    storage     = "StorageAccountsDiagnosticSettingsToWorkspace"
    automation  = "AutomationAccountsDiagnosticSettingsToWorkspace"
    dcr         = "DataCollectionRulesDiagnosticSettingsToWorkspace"
  }

  diag_remediation_tasks = {
    for pair in flatten([
      for sub_key, sub_id in local.remediation_subscriptions : [
        for pol_key, ref_id in local.diag_policy_references : {
          key    = "${sub_key}-${pol_key}"
          sub_id = sub_id
          ref_id = ref_id
        }
      ] if !startswith(sub_key, "brownfield-")
    ]) : pair.key => pair
  }

  diag_storage_ase = try(module.m08_diagnostics_storage_ase[0].id, null)

  diag_storage_aue = try(module.m08_diagnostics_storage[0].id, null)

  effective_connectivity_resource_groups = {
    for key, rg in var.connectivity_resource_groups : key => rg
    if !(contains(["connectivity.network-ause", "connectivity.dns-ause"], key) && !var.enable_secondary_region) && !(startswith(key, "connectivity.") && !var.deploy_connectivity)
  }

  experteq_base_rules = [
    {
      name                         = "Azure_LoadBalancer_InBound"
      priority                     = 1001
      direction                    = "Inbound"
      access                       = "Allow"
      protocol                     = "*"
      source_port_range            = "*"
      source_address_prefix        = "AzureLoadBalancer"
      source_address_prefixes      = null
      destination_address_prefix   = "*"
      destination_address_prefixes = null
      destination_port_range       = null
      destination_port_ranges      = ["80", "443", "8080"]
    },
    {
      name                         = "Azure_ServiceFabric_InBound"
      priority                     = 1002
      direction                    = "Inbound"
      access                       = "Allow"
      protocol                     = "*"
      source_port_range            = "*"
      source_address_prefix        = "ServiceFabric"
      source_address_prefixes      = null
      destination_address_prefix   = "*"
      destination_address_prefixes = null
      destination_port_range       = "*"
      destination_port_ranges      = null
    },
    {
      name                         = "EXPDC_Infrastructure_DC_Shared_InBound"
      priority                     = 1010
      direction                    = "Inbound"
      access                       = "Allow"
      protocol                     = "*"
      source_port_range            = "*"
      source_address_prefix        = null
      source_address_prefixes      = ["10.254.150.64/26", "168.217.20.0/24", "168.217.30.160/28", "168.217.38.0/24"]
      destination_address_prefix   = "VirtualNetwork"
      destination_address_prefixes = null
      destination_port_range       = "*"
      destination_port_ranges      = null
    },
    {
      name                         = "Default_Deny_InBound_Override"
      priority                     = 4096
      direction                    = "Inbound"
      access                       = "Deny"
      protocol                     = "*"
      source_port_range            = "*"
      source_address_prefix        = "*"
      source_address_prefixes      = null
      destination_address_prefix   = "*"
      destination_address_prefixes = null
      destination_port_range       = "*"
      destination_port_ranges      = null
    },
    # ===== OUTBOUND (14 rules) =====
    {
      name                         = "Qualys_Datacenter_OutBound"
      priority                     = 880
      direction                    = "Outbound"
      access                       = "Allow"
      protocol                     = "Tcp"
      source_port_range            = "*"
      source_address_prefix        = "VirtualNetwork"
      source_address_prefixes      = null
      destination_address_prefix   = null
      destination_address_prefixes = ["64.39.104.113", "154.59.121.74"]
      destination_port_range       = "443"
      destination_port_ranges      = null
    },
    {
      name                         = "Azure_Storage_AustraliaEast_OutBound"
      priority                     = 1000
      direction                    = "Outbound"
      access                       = "Allow"
      protocol                     = "Tcp"
      source_port_range            = "*"
      source_address_prefix        = "VirtualNetwork"
      source_address_prefixes      = null
      destination_address_prefix   = "Storage.AustraliaEast"
      destination_address_prefixes = null
      destination_port_range       = null
      destination_port_ranges      = ["80", "443", "445"]
    },
    {
      name                         = "Azure_Storage_AustraliaSouthEast_OutBound"
      priority                     = 1001
      direction                    = "Outbound"
      access                       = "Allow"
      protocol                     = "Tcp"
      source_port_range            = "*"
      source_address_prefix        = "VirtualNetwork"
      source_address_prefixes      = null
      destination_address_prefix   = "Storage.AustraliaSoutheast"
      destination_address_prefixes = null
      destination_port_range       = null
      destination_port_ranges      = ["80", "443", "445"]
    },
    {
      name                         = "Azure_ActiveDirectory_OutBound"
      priority                     = 1002
      direction                    = "Outbound"
      access                       = "Allow"
      protocol                     = "Tcp"
      source_port_range            = "*"
      source_address_prefix        = "VirtualNetwork"
      source_address_prefixes      = null
      destination_address_prefix   = "AzureActiveDirectory"
      destination_address_prefixes = null
      destination_port_range       = null
      destination_port_ranges      = ["443", "636", "389", "5986"]
    },
    {
      name                         = "Azure_Backup_OutBound"
      priority                     = 1003
      direction                    = "Outbound"
      access                       = "Allow"
      protocol                     = "Tcp"
      source_port_range            = "*"
      source_address_prefix        = "VirtualNetwork"
      source_address_prefixes      = null
      destination_address_prefix   = "AzureBackup"
      destination_address_prefixes = null
      destination_port_range       = null
      destination_port_ranges      = ["80", "443"]
    },
    {
      name                         = "Azure_ServiceFabric_OutBound"
      priority                     = 1004
      direction                    = "Outbound"
      access                       = "Allow"
      protocol                     = "Tcp"
      source_port_range            = "*"
      source_address_prefix        = "*"
      source_address_prefixes      = null
      destination_address_prefix   = "ServiceFabric"
      destination_address_prefixes = null
      destination_port_range       = "*"
      destination_port_ranges      = null
    },
    {
      name                         = "Azure_Monitor_OutBound"
      priority                     = 1005
      direction                    = "Outbound"
      access                       = "Allow"
      protocol                     = "*"
      source_port_range            = "*"
      source_address_prefix        = "VirtualNetwork"
      source_address_prefixes      = null
      destination_address_prefix   = "AzureMonitor"
      destination_address_prefixes = null
      destination_port_range       = "443"
      destination_port_ranges      = null
    },
    {
      name                         = "Azure_Service_IP_OutBound"
      priority                     = 1007
      direction                    = "Outbound"
      access                       = "Allow"
      protocol                     = "*"
      source_port_range            = "*"
      source_address_prefix        = "VirtualNetwork"
      source_address_prefixes      = null
      destination_address_prefix   = "168.63.129.16"
      destination_address_prefixes = null
      destination_port_range       = null
      destination_port_ranges      = ["80", "443", "32526"]
    },
    {
      name                         = "Azure_Storage_OutBound"
      priority                     = 1008
      direction                    = "Outbound"
      access                       = "Allow"
      protocol                     = "Tcp"
      source_port_range            = "*"
      source_address_prefix        = "VirtualNetwork"
      source_address_prefixes      = null
      destination_address_prefix   = "Storage"
      destination_address_prefixes = null
      destination_port_range       = null
      destination_port_ranges      = ["80", "443", "445"]
    },
    {
      name                         = "Azure_SiteRecovery_OutBound"
      priority                     = 1009
      direction                    = "Outbound"
      access                       = "Allow"
      protocol                     = "Tcp"
      source_port_range            = "*"
      source_address_prefix        = "VirtualNetwork"
      source_address_prefixes      = null
      destination_address_prefix   = "AzureSiteRecovery"
      destination_address_prefixes = null
      destination_port_range       = "443"
      destination_port_ranges      = null
    },
    {
      name                         = "Azure_EventHub_AustraliaEast_OutBound"
      priority                     = 1010
      direction                    = "Outbound"
      access                       = "Allow"
      protocol                     = "Tcp"
      source_port_range            = "*"
      source_address_prefix        = "VirtualNetwork"
      source_address_prefixes      = null
      destination_address_prefix   = "EventHub.AustraliaEast"
      destination_address_prefixes = null
      destination_port_range       = "443"
      destination_port_ranges      = null
    },
    {
      name                         = "Azure_EventHub_AustraliaSouthEast_OutBound"
      priority                     = 1011
      direction                    = "Outbound"
      access                       = "Allow"
      protocol                     = "Tcp"
      source_port_range            = "*"
      source_address_prefix        = "VirtualNetwork"
      source_address_prefixes      = null
      destination_address_prefix   = "EventHub.AustraliaSoutheast"
      destination_address_prefixes = null
      destination_port_range       = "443"
      destination_port_ranges      = null
    },
    {
      name                         = "EXPDC_Infrastructure_DC_Shared_OutBound"
      priority                     = 1040
      direction                    = "Outbound"
      access                       = "Allow"
      protocol                     = "*"
      source_port_range            = "*"
      source_address_prefix        = "VirtualNetwork"
      source_address_prefixes      = null
      destination_address_prefix   = null
      destination_address_prefixes = ["10.254.150.64/26", "168.217.20.0/24", "168.217.30.160/28", "168.217.38.0/24"]
      destination_port_range       = "*"
      destination_port_ranges      = null
    },
    {
      name                         = "Default_Deny_OutBound_Override"
      priority                     = 4096
      direction                    = "Outbound"
      access                       = "Deny"
      protocol                     = "*"
      source_port_range            = "*"
      source_address_prefix        = "*"
      source_address_prefixes      = null
      destination_address_prefix   = "*"
      destination_address_prefixes = null
      destination_port_range       = "*"
      destination_port_ranges      = null
    },
  ]

  fim_recommended_rules = jsonencode([
    {
      RuleId          = "4bdd36b1-fba9-4c89-d482-59bfee6e1767"
      RuleName        = "Recommended to monitor"
      RuleDescription = "Recommended critical entities for monitoring"
      IsCustomRule    = false
      ChangeType      = "CMDR"
      IsEnabled       = true
      MonitoredEntities = {
        WindowsFiles = [
          { Path = "\\Windows\\system.ini" },
          { Path = "\\Windows\\win.ini" },
          { Path = "\\Windows\\regedit.exe" },
          { Path = "\\Windows\\explorer.exe" },
          { Path = "\\Windows\\System32\\userinit.exe" },
          { Path = "autoexec.bat" },
          { Path = "boot.ini" },
          { Path = "config.sys" },
        ]
        LinuxFiles = [
          { Path = "/bin/login" },
          { Path = "/bin/passwd" },
          { Path = "/etc/crontab" },
          { Path = "/etc/*.conf" },
          { Path = "/usr/bin/" },
          { Path = "/usr/sbin/" },
          { Path = "/bin/" },
          { Path = "/sbin/" },
          { Path = "/boot/" },
          { Path = "/usr/local/bin/" },
          { Path = "/usr/local/sbin/" },
          { Path = "/opt/bin/" },
          { Path = "/opt/sbin/" },
          { Path = "/etc/init.d/" },
          { Path = "/etc/cron.hourly/" },
          { Path = "/etc/cron.daily/" },
          { Path = "/etc/cron.weekly/" },
          { Path = "/etc/cron.monthly/" },
        ]
        Registries = [
          { Path = "hklm\\SOFTWARE\\Microsoft\\Windows NT\\CurrentVersion\\Windows\\loadappinit_dlls" },
          { Path = "hklm\\SOFTWARE\\Microsoft\\Windows NT\\CurrentVersion\\Windows\\appinit_dlls" },
          { Path = "hklm\\SOFTWARE\\Microsoft\\Windows NT\\CurrentVersion\\Windows\\iconservicelib" },
          { Path = "hklm\\SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Explorer\\Shell Folders\\common startup" },
          { Path = "hklm\\SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Explorer\\Shell Folders\\startup" },
          { Path = "hklm\\SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Explorer\\User Shell Folders\\common startup" },
          { Path = "hklm\\SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Explorer\\User Shell Folders\\startup" },
          { Path = "hklm\\SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Run\\" },
          { Path = "hklm\\SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\RunOnce\\" },
          { Path = "hklm\\SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\RunServicesOnce\\" },
          { Path = "hklm\\SOFTWARE\\WOW6432Node\\Microsoft\\Windows NT\\CurrentVersion\\Windows\\appinit_dlls" },
          { Path = "hklm\\SOFTWARE\\WOW6432Node\\Microsoft\\Windows NT\\CurrentVersion\\Windows\\loadappinit_dlls" },
          { Path = "hklm\\SOFTWARE\\WOW6432Node\\Microsoft\\Windows\\CurrentVersion\\Explorer\\Shell Folders\\common startup" },
          { Path = "hklm\\SOFTWARE\\WOW6432Node\\Microsoft\\Windows\\CurrentVersion\\Explorer\\Shell Folders\\startup" },
          { Path = "hklm\\SOFTWARE\\WOW6432Node\\Microsoft\\Windows\\CurrentVersion\\Explorer\\User Shell Folders\\common startup" },
          { Path = "hklm\\SOFTWARE\\WOW6432Node\\Microsoft\\Windows\\CurrentVersion\\Explorer\\User Shell Folders\\startup" },
          { Path = "hklm\\SOFTWARE\\WOW6432Node\\Microsoft\\Windows\\CurrentVersion\\Run\\" },
          { Path = "hklm\\SOFTWARE\\WOW6432Node\\Microsoft\\Windows\\CurrentVersion\\RunOnce\\" },
          { Path = "hklm\\SOFTWARE\\WOW6432Node\\Microsoft\\Cryptography\\OID\\" },
          { Path = "hklm\\SOFTWARE\\Microsoft\\Cryptography\\OID\\" },
          { Path = "hklm\\SECURITY\\POLICY\\SECRETS\\" },
        ]
      }
    }
  ])

  hub_aue_rg_name = try(regex("resourceGroups/([^/]+)", module.alz_connectivity[0].virtual_network_resource_ids["australiaeast"])[0], "")

  hub_aue_vnet_name = try(regex("[^/]+$", module.alz_connectivity[0].virtual_network_resource_ids["australiaeast"]), "")

  hub_ause_rg_name = try(regex("resourceGroups/([^/]+)", module.alz_connectivity[0].virtual_network_resource_ids["australiasoutheast"])[0], null)

  hub_ause_vnet_name = try(regex("[^/]+$", module.alz_connectivity[0].virtual_network_resource_ids["australiasoutheast"]), null)

  identity_mg_id = module.management_groups.identity_mg_id

  identity_subscription_id = var.existing_subscriptions["identity"].subscription_id

  landing_zones_mg_id = module.management_groups.landing_zones_mg_id

  law_table_retention_assignment = var.deploy_law_table_retention_policy ? {
    "law-tbl-retention" = {
      management_group_id  = module.management_groups.root_mg_id
      policy_definition_id = module.policy_definitions.policy_definition_ids["deploy-law-table-retention"]
      display_name         = "Deploy LAW Table Retention ${var.law_total_retention_days} Days"
      description          = "Forces totalRetentionInDays=${var.law_total_retention_days} on all LAW tables."
      enforce              = true
      identity_type        = "SystemAssigned"
      location             = var.default_location
      parameters = jsonencode({
        totalRetentionDays = { value = var.law_total_retention_days }
      })
    }
  } : {}

  lighthouse_all_subscription_ids = merge(
    {
      for k, v in var.existing_subscriptions : k => v.subscription_id
      if !contains([for b in values(var.brownfield_spoke_subscription_ids) : b.subscription_id], v.subscription_id)
      && !(k == "connectivity" && !var.deploy_connectivity)
    },
    var.deploy_spokes ? { for k, v in var.spoke_subscription_ids : "client-${k}" => v } : {},
    {
      for k, v in var.brownfield_spoke_subscription_ids : "brownfield-${k}" => v.subscription_id
    }
  )

  link_storage_to_la = var.enable_la_linked_storage && var.deploy_m01_log_analytics && var.deploy_m08_diagnostics_storage

  location_abbrev = {
    "australiaeast"      = "aue"
    "australiasoutheast" = "ause"
    "eastus"             = "eus"
    "westus"             = "wus"
    "westeurope"         = "weu"
    "northeurope"        = "neu"
  }

  m02_can_deploy = var.deploy_m02_automation && var.deploy_m01_log_analytics

  m04_can_deploy = var.deploy_m04_alerts && var.deploy_m01_log_analytics && var.deploy_m03_action_groups

  m07_can_deploy = var.deploy_m07_dcr && var.deploy_m01_log_analytics

  m08_self_diagnostics_can_deploy = var.deploy_m08_diagnostics_storage && var.deploy_m01_log_analytics && var.enable_m08_self_diagnostics

  management_dcr_configurations = var.disable_default_dcrs ? tomap({}) : {

    # ═══════════════════════════════════════════════════════════════════════════
    # DCR - Windows Performance Counters
    # ═══════════════════════════════════════════════════════════════════════════
    "dcr-windows-performance" = {
      location            = null # injected via module default_location
      resource_group_name = null # injected via module default_resource_group_name
      description         = "Performance counters for all Windows VMs"
      kind                = "Windows"

      destinations = {
        log_analytics = {
          "central-workspace" = {
            workspace_resource_id = null # injected via module default_workspace_resource_id
            name                  = "central-workspace"
          }
        }
      }

      data_flow = [{
        streams      = ["Microsoft-Perf"]
        destinations = ["central-workspace"]
      }]

      data_sources = {
        performance_counter = [{
          streams                       = ["Microsoft-Perf"]
          sampling_frequency_in_seconds = var.dcr_windows_perf_sampling_frequency
          counter_specifiers = [
            "\\Processor Information(_Total)\\% Processor Time",
            "\\Processor Information(_Total)\\% Privileged Time",
            "\\Processor Information(_Total)\\% User Time",
            "\\Memory\\Available Bytes",
            "\\Memory\\% Committed Bytes In Use",
            "\\Memory\\Cache Bytes",
            "\\LogicalDisk(_Total)\\% Free Space",
            "\\LogicalDisk(_Total)\\Free Megabytes",
            "\\LogicalDisk(_Total)\\Avg. Disk sec/Read",
            "\\LogicalDisk(_Total)\\Avg. Disk sec/Write",
            "\\LogicalDisk(_Total)\\Disk Transfers/sec",
            "\\Network Interface(*)\\Bytes Total/sec",
            "\\Network Interface(*)\\Bytes Sent/sec",
            "\\Network Interface(*)\\Bytes Received/sec"
          ]
          name = "perfCounterDataSource"
        }]
      }

      tags = { DCRType = "Performance", OSType = "Windows", Archetypes = "All" }
    }

    # ═══════════════════════════════════════════════════════════════════════════
    # DCR - Linux Performance Counters
    # ═══════════════════════════════════════════════════════════════════════════
    "dcr-linux-performance" = {
      location            = null # injected via module default_location
      resource_group_name = null # injected via module default_resource_group_name
      description         = "Performance counters for all Linux VMs"
      kind                = "Linux"

      destinations = {
        log_analytics = {
          "central-workspace" = {
            workspace_resource_id = null # injected via module default_workspace_resource_id
            name                  = "central-workspace"
          }
        }
      }

      data_flow = [{
        streams      = ["Microsoft-Perf"]
        destinations = ["central-workspace"]
      }]

      data_sources = {
        performance_counter = [{
          streams                       = ["Microsoft-Perf"]
          sampling_frequency_in_seconds = var.dcr_windows_perf_sampling_frequency
          counter_specifiers = [
            "\\Processor Information(_Total)\\% Processor Time",
            "\\Memory\\Available MBytes Memory",
            "\\Memory\\% Used Memory",
            "\\Logical Disk(_Total)\\% Free Space",
            "\\Logical Disk(_Total)\\Free Megabytes",
            "\\Network(*)\\Total Bytes Transmitted",
            "\\Network(*)\\Total Bytes Received"
          ]
          name = "perfCounterDataSource"
        }]
      }

      tags = { DCRType = "Performance", OSType = "Linux", Archetypes = "All" }
    }

    # ═══════════════════════════════════════════════════════════════════════════
    # DCR - Windows Event Logs
    # ═══════════════════════════════════════════════════════════════════════════
    "dcr-windows-events" = {
      location            = null # injected via module default_location
      resource_group_name = null # injected via module default_resource_group_name
      description         = "Windows Event Logs collection"
      kind                = "Windows"

      destinations = {
        log_analytics = {
          "central-workspace" = {
            workspace_resource_id = null # injected via module default_workspace_resource_id
            name                  = "central-workspace"
          }
        }
      }

      data_flow = [{
        streams      = ["Microsoft-Event"]
        destinations = ["central-workspace"]
      }]

      data_sources = {
        windows_event_log = [{
          streams = ["Microsoft-Event"]
          x_path_queries = [
            "System!*[System[(Level=1 or Level=2 or Level=3)]]"
          ]
          name = "eventLogsDataSource"
        }]
      }

      tags = { DCRType = "EventLogs", OSType = "Windows", Archetypes = "All" }
    }
  }

  management_dcr_location = var.deploy_m01_log_analytics ? module.m01_log_analytics[0].outputs_for_m07.location : var.default_location

  management_dcr_resource_group_name = try(module.l01-subscription-vending-v2.resource_groups_by_subscription["management"]["monitoring"].name, "")

  management_dcr_workspace_id = var.deploy_m01_log_analytics ? module.m01_log_analytics[0].outputs_for_m07.workspace_resource_id : null

  management_default_runbooks = var.deploy_default_runbooks ? {
    "Start-TaggedVMs" = {
      runbook_type = "PowerShell"
      description  = "Start VMs with AutoStart=true tag"
      content      = <<-EOT
        param(
          [string]$TagName = "AutoStart",
          [string]$TagValue = "true"
        )
        Connect-AzAccount -Identity
        $VMs = Get-AzVM | Where-Object { $_.Tags[$TagName] -eq $TagValue }
        foreach ($VM in $VMs) {
          Write-Output "Starting VM: $($VM.Name)"
          Start-AzVM -Name $VM.Name -ResourceGroupName $VM.ResourceGroupName -NoWait
        }
        Write-Output "Start command sent to $($VMs.Count) VMs"
      EOT
    }
    "Stop-TaggedVMs" = {
      runbook_type = "PowerShell"
      description  = "Stop VMs with AutoStop=true tag"
      content      = <<-EOT
        param(
          [string]$TagName = "AutoStop",
          [string]$TagValue = "true"
        )
        Connect-AzAccount -Identity
        $VMs = Get-AzVM | Where-Object { $_.Tags[$TagName] -eq $TagValue }
        foreach ($VM in $VMs) {
          Write-Output "Stopping VM: $($VM.Name)"
          Stop-AzVM -Name $VM.Name -ResourceGroupName $VM.ResourceGroupName -Force -NoWait
        }
        Write-Output "Stop command sent to $($VMs.Count) VMs"
      EOT
    }
    "Cleanup-OldSnapshots" = {
      runbook_type = "PowerShell"
      description  = "Remove snapshots older than 30 days"
      content      = <<-EOT
        param([int]$RetentionDays = 30)
        Connect-AzAccount -Identity
        $threshold = (Get-Date).AddDays(-$RetentionDays)
        $snapshots = Get-AzSnapshot | Where-Object { $_.TimeCreated -lt $threshold }
        Write-Output "Found $($snapshots.Count) snapshots older than $RetentionDays days"
        foreach ($snap in $snapshots) {
          Write-Output "Removing snapshot: $($snap.Name)"
          Remove-AzSnapshot -ResourceGroupName $snap.ResourceGroupName -SnapshotName $snap.Name -Force
        }
        Write-Output "Cleanup complete"
      EOT
    }
  } : {}

  management_default_schedules = var.deploy_default_schedules ? tomap({
    "weekday-start-7am-aest" = {
      description = "Start VMs at 7 AM AEST weekdays"
      start_time  = "2026-06-19T07:00:00+10:00"
      frequency   = "Week"
      interval    = 1
      timezone    = "Australia/Sydney"
      week_days   = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday"]
      month_days  = []
      expiry_time = null
    }
    "weekday-stop-7pm-aest" = {
      description = "Stop VMs at 7 PM AEST weekdays"
      start_time  = "2026-06-19T19:00:00+10:00"
      frequency   = "Week"
      interval    = 1
      timezone    = "Australia/Sydney"
      week_days   = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday"]
      month_days  = []
      expiry_time = null
    }
    "monthly-cleanup-1st" = {
      description = "Monthly cleanup on 1st day at 2 AM AEST"
      start_time  = "2026-06-01T02:00:00+10:00"
      frequency   = "Month"
      interval    = 1
      timezone    = "Australia/Sydney"
      week_days   = []
      month_days  = [1]
      expiry_time = null
    }
  }) : tomap({})

  management_diagnostics = {
    for k, v in local.all_diagnostics_config : k => v if v.scope == "management"
  }

  management_mg_id = module.management_groups.management_mg_id

  management_monitored_subscriptions = concat(
    [
      var.existing_subscriptions["management"].subscription_id,
      var.existing_subscriptions["security"].subscription_id,
      var.existing_subscriptions["identity"].subscription_id,
    ],
    var.deploy_connectivity ? [var.existing_subscriptions["connectivity"].subscription_id] : []
  )

  management_subscription_id = var.existing_subscriptions["management"].subscription_id

  mesh_peering_aue_to_ause_name = var.enable_secondary_region ? "${local.hub_aue_vnet_name}-${local.hub_ause_vnet_name}" : ""

  monitor_law_id = try(module.m01_log_analytics_monitor[0].id, null)

  monitor_law_name = try(module.m01_log_analytics_monitor[0].name, null)

  monitor_law_workspace_id = try(module.m01_log_analytics_monitor[0].workspace_id, null)

  nsg_base_rules = var.base_nsg_rules

  nsg_keys_with_existing_deny_outbound = [
    "pep",
    "pls"
  ]

  online_nonprod_mg_id = module.management_groups.online_nonprod_mg_id

  online_prod_mg_id = module.management_groups.online_prod_mg_id

  platform_log_query_alerts = var.deploy_m01_log_analytics ? merge(
    {
      # =========================================================================                                                                                                                                                                                           
      # BACKUP ALERTS (3)                                                                                                                                                                                                                                                 
      # =========================================================================

      "backup-job-failure" = {
        description             = "Alert when Azure Backup jobs fail"
        enabled                 = true
        location                = var.default_location
        scopes                  = [module.m01_log_analytics[0].id]
        severity_level          = 1
        evaluation_frequency    = "PT15M"
        window_duration         = "PT1H"
        severity                = "critical"
        query                   = <<-QUERY
            AddonAzureBackupJobs
            | where JobOperation == "Backup"
            | where JobStatus == "Failed"
            | where TimeGenerated > ago(1h)
            | summarize FailedJobs = count() by BackupItemUniqueId, VaultName = ResourceId
            | where FailedJobs > 0
          QUERY
        threshold               = 0
        operator                = "GreaterThan"
        time_aggregation_method = "Count"
        action_group_ids        = []
        skip_query_validation   = false
        auto_mitigation_enabled = true
      }

      "backup-job-warning" = {
        description             = "Alert when Azure Backup jobs complete with warnings"
        enabled                 = true
        location                = var.default_location
        scopes                  = [module.m01_log_analytics[0].id]
        severity_level          = 2
        evaluation_frequency    = "PT30M"
        window_duration         = "PT1H"
        severity                = "warning"
        query                   = <<-QUERY
            AddonAzureBackupJobs
            | where JobOperation == "Backup"
            | where JobStatus == "CompletedWithWarnings"
            | where TimeGenerated > ago(1h)
            | summarize WarningJobs = count() by BackupItemUniqueId, VaultName = ResourceId
            | where WarningJobs > 0
          QUERY
        threshold               = 0
        operator                = "GreaterThan"
        time_aggregation_method = "Count"
        action_group_ids        = []
        skip_query_validation   = false
        auto_mitigation_enabled = true
      }

      "backup-no-recent-recovery-point" = {
        description             = "Alert when no successful backup in last 26 hours (RPO breach)"
        enabled                 = true
        location                = var.default_location
        scopes                  = [module.m01_log_analytics[0].id]
        severity_level          = 1
        evaluation_frequency    = "PT1H"
        window_duration         = "PT1H"
        severity                = "critical"
        query                   = <<-QUERY
            AddonAzureBackupJobs
            | where JobOperation == "Backup" and JobStatus == "Completed"
            | summarize LastSuccess = max(TimeGenerated) by BackupItemUniqueId
            | where LastSuccess < ago(26h)
          QUERY
        threshold               = 0
        operator                = "GreaterThan"
        time_aggregation_method = "Count"
        action_group_ids        = []
        skip_query_validation   = false
        auto_mitigation_enabled = true
      }
    },

    # =========================================================================
    # SITE RECOVERY / REPLICATION ALERTS (3) — Conditional
    # Disabled by default. Enable only for clients with active ASR replication.
    # When disabled, prevents Resource Health alert spam from degraded query rules.
    # =========================================================================
    var.deploy_asr_alerts ? {
      "asr-replication-health-critical" = {
        description             = "Alert when ASR replication health is Critical"
        enabled                 = true
        location                = var.default_location
        scopes                  = [module.m01_log_analytics[0].id]
        severity_level          = 1
        evaluation_frequency    = "PT15M"
        window_duration         = "PT30M"
        severity                = "critical"
        query                   = <<-QUERY
            AzureDiagnostics
            | where Category == "AzureSiteRecoveryReplicatedItems"
            | where replicationHealth_s == "Critical"
            | where TimeGenerated > ago(30m)
            | summarize Count = count() by replicationProtectedItemName_s, primaryFabricName_s
            | where Count > 0
          QUERY
        threshold               = 0
        operator                = "GreaterThan"
        time_aggregation_method = "Count"
        action_group_ids        = []
        skip_query_validation   = true
        auto_mitigation_enabled = true
      }

      "asr-replication-health-warning" = {
        description             = "Alert when ASR replication health is Warning"
        enabled                 = true
        location                = var.default_location
        scopes                  = [module.m01_log_analytics[0].id]
        severity_level          = 2
        evaluation_frequency    = "PT30M"
        window_duration         = "PT1H"
        severity                = "warning"
        query                   = <<-QUERY
            AzureDiagnostics
            | where Category == "AzureSiteRecoveryReplicatedItems"
            | where replicationHealth_s == "Warning"
            | where TimeGenerated > ago(1h)
            | summarize Count = count() by replicationProtectedItemName_s, primaryFabricName_s
            | where Count > 0
          QUERY
        threshold               = 0
        operator                = "GreaterThan"
        time_aggregation_method = "Count"
        action_group_ids        = []
        skip_query_validation   = true
        auto_mitigation_enabled = true
      }

      "asr-failover-failure" = {
        description             = "Alert when ASR failover or test failover fails"
        enabled                 = true
        location                = var.default_location
        scopes                  = [module.m01_log_analytics[0].id]
        severity_level          = 1
        evaluation_frequency    = "PT15M"
        window_duration         = "PT1H"
        severity                = "critical"
        query                   = <<-QUERY
            AzureDiagnostics
            | where Category == "AzureSiteRecoveryJobs"
            | where OperationName in ("UnplannedFailover", "TestFailover", "PlannedFailover")
            | where ResultType == "Failed"
            | where TimeGenerated > ago(1h)
            | summarize Count = count() by OperationName, replicationProtectedItemName_s
            | where Count > 0
          QUERY
        threshold               = 0
        operator                = "GreaterThan"
        time_aggregation_method = "Count"
        action_group_ids        = []
        skip_query_validation   = true
        auto_mitigation_enabled = true
      }
    } : {},

    {
      # =========================================================================
      # UPDATE MANAGER ALERTS (3)
      # =========================================================================

      "update-manager-patch-failure" = {
        description             = "Alert when Update Manager patching fails on VMs"
        enabled                 = true
        location                = var.default_location
        scopes                  = [module.m01_log_analytics[0].id]
        severity_level          = 2
        evaluation_frequency    = "PT1H"
        window_duration         = "PT6H"
        severity                = "warning"
        query                   = <<-QUERY
            UCServiceUpdateStatus
            | where UpdateClassification has_any ("Critical", "Security")
            | where UpdateState == "Failed"
            | where TimeGenerated > ago(6h)
            | summarize FailedUpdates = count() by DeviceName = Device, UpdateTitle = Title
            | where FailedUpdates > 0
          QUERY
        threshold               = 0
        operator                = "GreaterThan"
        time_aggregation_method = "Count"
        action_group_ids        = []
        skip_query_validation   = true
        auto_mitigation_enabled = true
      }

      "update-manager-missing-critical" = {
        description             = "Alert when VMs have missing critical/security updates for over 7 days"
        enabled                 = true
        location                = var.default_location
        scopes                  = [module.m01_log_analytics[0].id]
        severity_level          = 2
        evaluation_frequency    = "P1D"
        window_duration         = "P1D"
        severity                = "warning"
        query                   = <<-QUERY
            UCServiceUpdateStatus
            | where UpdateClassification has_any ("Critical", "Security")
            | where UpdateState == "Needed"
            | where TimeGenerated > ago(1d)
            | summarize MissingUpdates = dcount(Title) by Device
            | where MissingUpdates > 0
          QUERY
        threshold               = 0
        operator                = "GreaterThan"
        time_aggregation_method = "Count"
        action_group_ids        = []
        skip_query_validation   = true
        auto_mitigation_enabled = false
      }

      "update-manager-assessment-failure" = {
        description             = "Alert when Update Manager assessment scan fails"
        enabled                 = true
        location                = var.default_location
        scopes                  = [module.m01_log_analytics[0].id]
        severity_level          = 3
        evaluation_frequency    = "P1D"
        window_duration         = "P1D"
        severity                = "warning"
        query                   = <<-QUERY
            UCClient
            | where TimeGenerated > ago(1d)
            | where AssessmentStatus == "Failed"
            | summarize Count = count() by Device, OSType
            | where Count > 0
          QUERY
        threshold               = 0
        operator                = "GreaterThan"
        time_aggregation_method = "Count"
        action_group_ids        = []
        skip_query_validation   = true
        auto_mitigation_enabled = false
      }
    }
  ) : {}

  platform_mg_id = module.management_groups.platform_mg_id

  primary_location = var.default_location

  primary_region = local.location_abbrev[var.default_location]

  remediation_subscriptions = {
    for sub_id, keys in local.sub_to_first_key :
    keys[0] => sub_id
  }

  rg_purpose_map = {
    network        = "Hub Virtual Network"
    firewall       = "Azure Firewall"
    dns            = "Private DNS Zones"
    gateway        = "VPN and ExpressRoute Gateway"
    bastion        = "Azure Bastion"
    appgateway     = "Application Gateway WAF"
    networkwatcher = "Network Watcher and Flow Logs"
  }

  root_mg_id = module.management_groups.root_mg_id

  s02_can_deploy = var.deploy_s02_sentinel && var.deploy_m01_log_analytics

  sandbox_exempted_assignments = var.enable_sandbox_exemptions ? [
    for assignment_key in var.sandbox_exempted_policy_assignments :
    lookup(local.assignment_ids, assignment_key, assignment_key)
  ] : []

  sandbox_mg_id = module.management_groups.sandbox_mg_id

  secondary_region = local.location_abbrev[var.secondary_location]

  security_dcr_configurations = var.disable_default_dcrs ? tomap({}) : {

    # ═══════════════════════════════════════════════════════════════════════════
    # DCR - Linux Syslog (aligné client - 10 facilities, 8 levels)
    # ═══════════════════════════════════════════════════════════════════════════
    ("${local.security_dcr_name_prefix}-linux") = {
      location            = null # injected via module default_location
      resource_group_name = null # injected via module default_resource_group_name
      description         = "Linux Syslog collection - all facilities and levels"
      kind                = "Linux"

      destinations = {
        log_analytics = {
          "central-workspace" = {
            workspace_resource_id = null # injected via module default_workspace_resource_id
            name                  = "central-workspace"
          }
        }
      }

      data_flow = [{
        streams      = ["Microsoft-Syslog"]
        destinations = ["central-workspace"]
      }]

      data_sources = {
        syslog = [{
          streams        = ["Microsoft-Syslog"]
          facility_names = ["auth", "authpriv", "cron", "daemon", "ftp", "kern", "mail", "syslog", "user", "uucp"]
          log_levels     = ["Debug", "Info", "Notice", "Warning", "Error", "Critical", "Alert", "Emergency"]
          name           = "syslogDataSource"
        }]
      }

      tags = { DCRType = "Syslog", OSType = "Linux", Archetypes = "All" }
    }

    # ═══════════════════════════════════════════════════════════════════════════
    # DCR - Windows Security Events Custom (39 Event IDs)
    # ═══════════════════════════════════════════════════════════════════════════
    ("${local.security_dcr_name_prefix}-WindowSecurityEvents-Custom") = {
      location            = null # injected via module default_location
      resource_group_name = null # injected via module default_resource_group_name
      description         = "Windows Security Events - Custom event IDs for advanced threat detection"
      kind                = "Windows"

      destinations = {
        log_analytics = {
          "central-workspace" = {
            workspace_resource_id = null # injected via module default_workspace_resource_id
            name                  = "central-workspace"
          }
        }
      }

      data_flow = [{
        streams      = ["Microsoft-SecurityEvent"]
        destinations = ["central-workspace"]
      }]

      data_sources = {
        windows_event_log = [{
          streams = ["Microsoft-SecurityEvent"]
          x_path_queries = [
            "Security!*[System[(EventID=4609) or (EventID=4612) or (EventID=4615) or (EventID=4616) or (EventID=4618) or (EventID=4621) or (EventID=4646) or (EventID=4698) or (EventID=4699) or (EventID=4701) or (EventID=4743) or (EventID=4777) or (EventID=4780) or (EventID=4906) or (EventID=4947) or (EventID=4949) or (EventID=4950) or (EventID=4954) or (EventID=4964) or (EventID=5025)]]",
            "Security!*[System[(EventID=5031) or (EventID=5034) or (EventID=5035) or (EventID=5037) or (EventID=5138) or (EventID=5139) or (EventID=5141) or (EventID=5142) or (EventID=5143) or (EventID=5144) or (EventID=5146) or (EventID=5148) or (EventID=5149) or (EventID=6274) or (EventID=6275) or (EventID=6276) or (EventID=6277) or (EventID=6279) or (EventID=6280)]]"
          ]
          name = "securityCustomDataSource"
        }]
      }

      tags = { DCRType = "SecurityEvents", OSType = "Windows", Tier = "Custom", Archetypes = "All" }
    }

    # ═══════════════════════════════════════════════════════════════════════════
    # DCR - Windows Security Events Common (~150 Event IDs + AppLocker)
    # ═══════════════════════════════════════════════════════════════════════════
    ("${local.security_dcr_name_prefix}-windowsSecurityEvents") = {
      location            = null # injected via module default_location
      resource_group_name = null # injected via module default_resource_group_name
      description         = "Windows Security Events - Common event IDs for Sentinel baseline"
      kind                = "Windows"

      destinations = {
        log_analytics = {
          "central-workspace" = {
            workspace_resource_id = null # injected via module default_workspace_resource_id
            name                  = "central-workspace"
          }
        }
      }

      data_flow = [{
        streams      = ["Microsoft-SecurityEvent"]
        destinations = ["central-workspace"]
      }]

      data_sources = {
        windows_event_log = [{
          streams = ["Microsoft-SecurityEvent"]
          x_path_queries = [
            "Security!*[System[(EventID=1) or (EventID=299) or (EventID=300) or (EventID=324) or (EventID=340) or (EventID=403) or (EventID=404) or (EventID=410) or (EventID=411) or (EventID=412) or (EventID=413) or (EventID=431) or (EventID=500) or (EventID=501) or (EventID=1100)]]",
            "Security!*[System[(EventID=1102) or (EventID=1107) or (EventID=1108) or (EventID=4608) or (EventID=4610) or (EventID=4611) or (EventID=4614) or (EventID=4622) or (EventID=4624) or (EventID=4625) or (EventID=4634) or (EventID=4647) or (EventID=4648) or (EventID=4649) or (EventID=4657)]]",
            "Security!*[System[(EventID=4661) or (EventID=4662) or (EventID=4663) or (EventID=4665) or (EventID=4666) or (EventID=4667) or (EventID=4688) or (EventID=4670) or (EventID=4672) or (EventID=4673) or (EventID=4674) or (EventID=4675) or (EventID=4689) or (EventID=4697) or (EventID=4700)]]",
            "Security!*[System[(EventID=4702) or (EventID=4704) or (EventID=4705) or (EventID=4716) or (EventID=4717) or (EventID=4718) or (EventID=4719) or (EventID=4720) or (EventID=4722) or (EventID=4723) or (EventID=4724) or (EventID=4725) or (EventID=4726) or (EventID=4727) or (EventID=4728)]]",
            "Security!*[System[(EventID=4729) or (EventID=4733) or (EventID=4732) or (EventID=4735) or (EventID=4737) or (EventID=4738) or (EventID=4739) or (EventID=4740) or (EventID=4742) or (EventID=4744) or (EventID=4745) or (EventID=4746) or (EventID=4750) or (EventID=4751) or (EventID=4752)]]",
            "Security!*[System[(EventID=4754) or (EventID=4755) or (EventID=4756) or (EventID=4757) or (EventID=4760) or (EventID=4761) or (EventID=4762) or (EventID=4764) or (EventID=4767) or (EventID=4768) or (EventID=4771) or (EventID=4774) or (EventID=4778) or (EventID=4779) or (EventID=4781)]]",
            "Security!*[System[(EventID=4793) or (EventID=4797) or (EventID=4798) or (EventID=4799) or (EventID=4800) or (EventID=4801) or (EventID=4802) or (EventID=4803) or (EventID=4825) or (EventID=4826) or (EventID=4870) or (EventID=4886) or (EventID=4887) or (EventID=4888) or (EventID=4893)]]",
            "Security!*[System[(EventID=4898) or (EventID=4902) or (EventID=4904) or (EventID=4905) or (EventID=4907) or (EventID=4931) or (EventID=4932) or (EventID=4933) or (EventID=4946) or (EventID=4948) or (EventID=4956) or (EventID=4985) or (EventID=5024) or (EventID=5033) or (EventID=5059)]]",
            "Security!*[System[(EventID=5136) or (EventID=5137) or (EventID=5140) or (EventID=5145) or (EventID=5632) or (EventID=6144) or (EventID=6145) or (EventID=6272) or (EventID=6273) or (EventID=6278) or (EventID=6416) or (EventID=6423) or (EventID=6424) or (EventID=8001) or (EventID=8002)]]",
            "Security!*[System[(EventID=8003) or (EventID=8004) or (EventID=8005) or (EventID=8006) or (EventID=8007) or (EventID=8222) or (EventID=26401) or (EventID=30004)]]",
            "Microsoft-Windows-AppLocker/EXE and DLL!*[System[(EventID=8001) or (EventID=8002) or (EventID=8003) or (EventID=8004)]]",
            "Microsoft-Windows-AppLocker/MSI and Script!*[System[(EventID=8005) or (EventID=8006) or (EventID=8007)]]"
          ]
          name = "securityCommonDataSource"
        }]
      }

      tags = { DCRType = "SecurityEvents", OSType = "Windows", Tier = "Common", Archetypes = "All" }
    }

  }

  security_dcr_location = var.deploy_m01_log_analytics ? module.m01_log_analytics[0].outputs_for_m07.location : var.default_location

  security_dcr_name_prefix = "${lower(var.root_id)}${local.tas_environment_code}aea1dcrazure01"

  security_dcr_resource_group_name = try(module.l01-subscription-vending-v2.resource_groups_by_subscription["security"]["sentinel"].name, "")

  security_subscription_id = var.existing_subscriptions["security"].subscription_id

  spoke_common = {
    root_id                    = var.root_id
    workload                   = var.spoke_workload
    location                   = var.default_location
    hub_vnet_id                = try(module.alz_connectivity[0].virtual_network_resource_ids["australiaeast"], "")
    hub_vnet_name              = try(module.alz_connectivity[0].virtual_network_resource_names["australiaeast"], "")
    hub_resource_group_name    = try(module.l01-subscription-vending-v2.resource_groups_by_subscription["connectivity"]["network-aue"].name, "")
    firewall_private_ip        = try(module.alz_connectivity[0].firewall_private_ip_addresses["australiaeast"], "")
    log_analytics_workspace_id = var.deploy_m01_log_analytics ? module.m01_log_analytics[0].id : ""
    tags                       = local.connectivity_tags
    bastion_subnet_prefix      = var.hub_subnets_aue.bastion_subnet
  }

  spoke_common_dns_zone_links = {
    database = {
      zone_name           = "privatelink.database.windows.net"
      resource_group_name = try(module.l01-subscription-vending-v2.resource_groups_by_subscription["connectivity"]["dns-aue"].name, "")
    }
    blob = {
      zone_name           = "privatelink.blob.core.windows.net"
      resource_group_name = try(module.l01-subscription-vending-v2.resource_groups_by_subscription["connectivity"]["dns-aue"].name, "")
    }
    vault = {
      zone_name           = "privatelink.vaultcore.azure.net"
      resource_group_name = try(module.l01-subscription-vending-v2.resource_groups_by_subscription["connectivity"]["dns-aue"].name, "")
    }
    fabric = {
      zone_name           = "privatelink.fabric.microsoft.com"
      resource_group_name = try(module.l01-subscription-vending-v2.resource_groups_by_subscription["connectivity"]["dns-aue"].name, "")
    }
    file = {
      zone_name           = "privatelink.file.core.windows.net"
      resource_group_name = try(module.l01-subscription-vending-v2.resource_groups_by_subscription["connectivity"]["dns-aue"].name, "")
    }
    queue = {
      zone_name           = "privatelink.queue.core.windows.net"
      resource_group_name = try(module.l01-subscription-vending-v2.resource_groups_by_subscription["connectivity"]["dns-aue"].name, "")
    }
    table = {
      zone_name           = "privatelink.table.core.windows.net"
      resource_group_name = try(module.l01-subscription-vending-v2.resource_groups_by_subscription["connectivity"]["dns-aue"].name, "")
    }
    servicebus = {
      zone_name           = "privatelink.servicebus.windows.net"
      resource_group_name = try(module.l01-subscription-vending-v2.resource_groups_by_subscription["connectivity"]["dns-aue"].name, "")
    }
    eventgrid = {
      zone_name           = "privatelink.eventgrid.azure.net"
      resource_group_name = try(module.l01-subscription-vending-v2.resource_groups_by_subscription["connectivity"]["dns-aue"].name, "")
    }
    siterecovery = {
      zone_name           = "privatelink.siterecovery.windowsazure.com"
      resource_group_name = try(module.l01-subscription-vending-v2.resource_groups_by_subscription["connectivity"]["dns-aue"].name, "")
    }
  }

  spoke_nsg_keys = [
    "aks",
    "pep",
    "jmp",
    "pls"
  ]

  sub_to_first_key = {
    for k, v in local.all_remediation_subs : v => k...
  }

  tags = {
    archuuid = "bd906f28-ddda-4429-a25e-58b6dbf2e0db"
    env      = "Development"
  }

  tags_connectivity = merge(
    var.global_tags,
    var.connectivity_tags
  )

  tags_governance = merge(
    var.global_tags,
    var.governance_tags
  )

  tags_identity = merge(
    var.global_tags,
    var.identity_tags
  )

  tags_landing_zone = merge(
    var.global_tags,
    var.landing_zone_tags
  )

  tags_management = merge(
    var.global_tags,
    var.management_tags
  )

  tags_security = merge(
    var.global_tags,
    var.security_tags
  )

  tas_custom_rg_names = merge(
    {
      # CONNECTIVITY
      "connectivity.network-aue" = module.naming_rg_cnt_network_aue.resource_group.name
      "connectivity.dns-aue"     = module.naming_rg_cnt_dns_aue.resource_group.name
      "connectivity.monitoring"  = module.naming_rg_cnt_monitoring.resource_group.name

      # MANAGEMENT
      "management.monitoring" = module.naming_rg_mgt_monitoring.resource_group.name
      "management.automation" = module.naming_rg_mgt_automation.resource_group.name
      "management.tfstate"    = module.naming_rg_mgt_tfstate.resource_group.name
      # IDENTITY
      "identity.monitoring" = module.naming_rg_idt_monitoring.resource_group.name

      # SECURITY
      "security.keyvault"   = module.naming_rg_sec_keyvault.resource_group.name
      "security.defender"   = module.naming_rg_sec_defender.resource_group.name
      "security.sentinel"   = module.naming_rg_law_sentinel.resource_group.name
      "security.monitoring" = module.naming_rg_sec_monitoring.resource_group.name
    },
    var.enable_secondary_region ? {
      "connectivity.network-ause" = module.naming_rg_cnt_network_ase.resource_group.name
      "connectivity.dns-ause"     = module.naming_rg_cnt_dns_ase.resource_group.name
    } : {}
  )

  tas_environment_code = lookup(
    local.tas_environment_map,
    lower(var.connectivity_environment),
    "p"
  )

  tas_environment_map = {
    "prod"          = "p"
    "production"    = "p"
    "nonprod"       = "n"
    "nonproduction" = "n"
    "dev"           = "n"
    "test"          = "n"
    "uat"           = "n"
    "stg"           = "n"
    "sandbox"       = "l"
    "isolated"      = "i"
    "lab"           = "l"
  }

  tas_flow_logs_storage_name = coalesce(var.flow_logs_storage_account_name, "${lower(var.root_id)}${local.tas_environment_code}${var.flow_logs_location_code}${var.flow_logs_tier}stadiag04")

  tas_flow_logs_storage_rg = coalesce(var.flow_logs_storage_account_rg, "${lower(var.root_id)}${local.tas_environment_code}aea1rgmanagement01")

  tas_naming_connectivity_ase = {
    hub_vnet        = try(module.naming_connectivity_ase[0].virtual_network.name, "")
    firewall        = try(module.naming_connectivity_ase[0].firewall.name, "")
    firewall_policy = try(module.naming_connectivity_ase[0].firewall_policy.name, "")
    bastion         = try(module.naming_connectivity_ase[0].bastion.name, "")
    vpn_gateway     = try(module.naming_connectivity_ase[0].vpn_gateway.name, "")
    er_gateway      = try(module.naming_connectivity_ase[0].express_route_gateway.name, "")
    dns_resolver    = try(module.naming_connectivity_ase[0].private_dns_zone.name, "")
    route_table     = try(module.naming_connectivity_ase[0].route_table.name, "")
    resource_group  = try(module.naming_connectivity_ase[0].resource_group.name, "")
    nsg             = try(module.naming_connectivity_ase[0].network_security_group.name, "")
    public_ip       = try(module.naming_connectivity_ase[0].public_ip.name, "")
  }

  tas_naming_connectivity_aue = {
    hub_vnet        = try(module.naming_connectivity_aue[0].virtual_network.name, "")
    firewall        = try(module.naming_connectivity_aue[0].firewall.name, "")
    firewall_policy = try(module.naming_connectivity_aue[0].firewall_policy.name, "")
    bastion         = try(module.naming_connectivity_aue[0].bastion.name, "")
    vpn_gateway     = try(module.naming_connectivity_aue[0].vpn_gateway.name, "")
    er_gateway      = try(module.naming_connectivity_aue[0].express_route_gateway.name, "")
    dns_resolver    = try(module.naming_connectivity_aue[0].private_dns_zone.name, "")
    route_table     = try(module.naming_connectivity_aue[0].route_table.name, "")
    resource_group  = try(module.naming_connectivity_aue[0].resource_group.name, "")
    nsg             = try(module.naming_connectivity_aue[0].network_security_group.name, "")
    public_ip       = try(module.naming_connectivity_aue[0].public_ip.name, "")
  }

  tas_naming_connectivity_global = {
    firewall_policy = try(module.naming_connectivity_global[0].firewall_policy.name, "")
  }

  tas_naming_identity = {
    managed_identity = module.naming_identity.identity.name
    resource_group   = module.naming_identity.resource_group.name
  }

  tas_naming_management = {
    log_analytics         = module.naming_law_sentinel.log_analytics_workspace.name
    log_analytics_monitor = module.naming_law_monitor.log_analytics_workspace.name
    automation_account    = module.naming_management.automation_account.name
    storage_account       = module.naming_management.storage_account.name_unique
    action_group          = module.naming_management.monitor_action_group.name
    dcr                   = module.naming_management.data_collection_rule.name
    recovery_vault        = module.naming_management.recovery_services_vault.name
    resource_group        = module.naming_management.resource_group.name
    app_insights          = module.naming_management.application_insights.name
  }

  tas_naming_route_tables = {
    spoke_dev   = var.deploy_spokes ? module.naming_rt_spoke_dev[0].route_table_default.name : ""
    hub_gateway = module.naming_rt_gateway.route_table_default.name # isvpaea1defaultrttazfwgateway
  }

  tas_naming_security = {
    key_vault      = module.naming_security.key_vault.name_unique
    resource_group = module.naming_security.resource_group.name
  }

  tas_rg_hub = {
    network_aue = module.naming_rg_cnt_network_aue.resource_group.name
    network_ase = module.naming_rg_cnt_network_ase.resource_group.name
    dns_aue     = module.naming_rg_cnt_dns_aue.resource_group.name
    dns_ase     = module.naming_rg_cnt_dns_ase.resource_group.name
  }

  tas_tfstate_storage_name = coalesce(var.tfstate_storage_account_name, "${lower(var.root_id)}${local.tas_environment_code}${var.tfstate_location_code}${var.tfstate_tier}statfstate01")

  tenant_id = var.root_parent_id

  valid_caf_management_groups = {
    for k, v in local.caf_management_groups : k => v
    if v != null
  }

  vpn_gw_id = null

}
