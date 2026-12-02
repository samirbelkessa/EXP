resource "azapi_resource_action" "sentinel_powerbi_connector" {
  provider = azapi.security

  count = local.s02_can_deploy && var.deploy_sentinel_powerbi ? 1 : 0

  depends_on = [
    module.s02-sentinel-v2,
    module.m01_log_analytics,
    time_sleep.wait_for_sentinel_rbac,
  ]
  type        = "Microsoft.SecurityInsights/dataConnectors@2023-02-01-preview"
  resource_id = "${module.m01_log_analytics[0].id}/providers/Microsoft.SecurityInsights/dataConnectors/OfficePowerBI"
  method      = "PUT"
  body = {
    kind = "OfficePowerBI"
    properties = {
      tenantId = var.root_parent_id
      dataTypes = {
        logs = {
          state = "Enabled"
        }
      }
    }
  }
}

resource "azurerm_monitor_diagnostic_setting" "fw_aue" {
  target_resource_id         = try(module.alz_connectivity[0].firewall_resource_ids["australiaeast"])
  name                       = "setByPolicy-LogAnalytics"
  log_analytics_workspace_id = module.m01_log_analytics[0].id
  count                      = var.deploy_m01_log_analytics && var.deploy_connectivity ? 1 : 0

  depends_on = [
    module.alz_connectivity,
    module.m01_log_analytics,
    azurerm_resource_policy_exemption.fw_aue_diag_terraform,
  ]

  enabled_log {
    category_group = "allLogs"
  }
}

resource "azurerm_resource_policy_exemption" "fw_aue_diag_terraform" {
  resource_id          = try(module.alz_connectivity[0].firewall_resource_ids["australiaeast"])
  policy_assignment_id = azurerm_management_group_policy_assignment.deploy_diag_settings_law.id
  name                 = "exempt-fw-aue-diag-terraform"
  exemption_category   = "Mitigated"
  display_name         = "AzFW AUE diag managed by Terraform"
  description          = "Azure Firewall diagnostic settings managed directly by Terraform with Resource Specific mode."
  count                = var.deploy_m01_log_analytics && var.deploy_connectivity ? 1 : 0

  depends_on = [
    module.alz_connectivity,
  ]
}

resource "azurerm_subnet_route_table_association" "fw_mgmt_aue" {
  provider = azurerm.connectivity

  subnet_id      = "${module.alz_connectivity[0].virtual_network_resource_ids["australiaeast"]}/subnets/AzureFirewallManagementSubnet"
  route_table_id = azurerm_route_table.fw_mgmt_aue[0].id
  count          = var.deploy_connectivity && var.enable_fw_management_subnet ? 1 : 0

  depends_on = [
    module.alz_connectivity,
  ]
}

module "naming_rt_spoke_dev" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//F02-naming-TAP?ref=main"


  tier        = 1
  region      = "aea"
  environment = local.tas_environment_code
  customer    = var.root_id
  context2    = "spkdev01"
  context1    = "t"
  count       = var.deploy_spokes ? 1 : 0

}

resource "azurerm_log_analytics_linked_storage_account" "custom_logs" {
  workspace_id        = module.m01_log_analytics[0].id
  resource_group_name = try(module.l01-subscription-vending-v2.resource_groups_by_subscription["management"]["monitoring"].name, "")
  data_source_type    = "CustomLogs"
  count               = local.link_storage_to_la ? 1 : 0

  storage_account_ids = [
    module.m08_diagnostics_storage[0].id,
  ]
}

resource "azurerm_log_analytics_linked_storage_account" "query" {
  workspace_id        = module.m01_log_analytics[0].id
  resource_group_name = try(module.l01-subscription-vending-v2.resource_groups_by_subscription["management"]["monitoring"].name, "")
  data_source_type    = "Query"
  count               = local.link_storage_to_la ? 1 : 0

  storage_account_ids = [
    module.m08_diagnostics_storage[0].id,
  ]
}

resource "azurerm_log_analytics_linked_storage_account" "alerts" {
  workspace_id        = module.m01_log_analytics[0].id
  resource_group_name = try(module.l01-subscription-vending-v2.resource_groups_by_subscription["management"]["monitoring"].name, "")
  data_source_type    = "Alerts"
  count               = local.link_storage_to_la ? 1 : 0

  storage_account_ids = [
    module.m08_diagnostics_storage[0].id,
  ]
}

resource "azurerm_subnet" "application_gateway" {
  virtual_network_name = module.alz_connectivity[0].virtual_network_resource_names["australiaeast"]
  resource_group_name  = try(module.l01-subscription-vending-v2.resource_groups_by_subscription["connectivity"]["network-aue"].name)
  name                 = "ApplicationGatewaySubnet"
  count                = var.enable_application_gateway && var.deploy_connectivity ? 1 : 0

  depends_on = [
    module.alz_connectivity,
    module.l01-subscription-vending-v2,
  ]

  address_prefixes = [
    var.application_gateway_subnet_address_prefix,
  ]
}

module "alz_connectivity" {
  source  = "Azure/avm-ptn-alz-connectivity-hub-and-spoke-vnet/azurerm"
  version = "0.14.7"

  hub_virtual_networks = merge(

    var.enable_secondary_region ? {
      australiasoutheast = {
        virtual_network_gateways = {
          subnet_address_prefix = var.hub_subnets_ause.gateway_subnet
        }
        private_dns_resolver = {
          tags                             = local.connectivity_tags
          subnet_address_prefix            = var.hub_subnets_ause.dns_resolver_inbound_subnet
          resource_group_name              = local.tas_custom_rg_names["connectivity.dns-ause"]
          name                             = local.connectivity_naming.dns_resolver_ause
          default_inbound_endpoint_enabled = true
        }
        location = var.secondary_location
        hub_virtual_network = {
          tags                 = local.connectivity_tags
          subnets              = local.connectivity_custom_subnets_ause
          name                 = local.connectivity_naming.hub_vnet_ause
          mesh_peering_enabled = false
          address_space        = var.hub_vnet_address_space_ause
        }
        firewall = {
          zones = [
          ]
          tags                             = local.connectivity_tags
          subnet_address_prefix            = var.hub_subnets_ause.firewall_subnet
          sku_tier                         = var.firewall_sku_tier
          sku_name                         = "AZFW_VNet"
          name                             = local.connectivity_naming.firewall_ause
          management_subnet_address_prefix = var.hub_subnets_ause.firewall_management_subnet
          management_ip_enabled            = false
          firewall_policy_id               = "/subscriptions/${local.connectivity_subscription_id_resolved}/resourceGroups/${local.tas_custom_rg_names["connectivity.network-aue"]}/providers/Microsoft.Network/firewallPolicies/${local.connectivity_naming.firewall_policy_ause}"
          default_ip_configuration = {
            public_ip_config = {
              zones = [
              ]
            }
          }
        }
        enabled_resources = {
          virtual_network_gateway_vpn           = false
          virtual_network_gateway_express_route = false
          private_dns_zones                     = false
          private_dns_resolver                  = var.enable_dns_resolver
          firewall_policy                       = false
          firewall                              = true
          bastion                               = false
        }
        default_parent_id = module.l01-subscription-vending-v2.resource_groups_by_subscription["connectivity"]["network-ause"].id
      }
    } : {},
    {
      australiaeast = {
        virtual_network_gateways = {
          vpn = var.enable_vpn_gateway ? {
            name                      = local.connectivity_naming.vpn_gateway_aue
            sku                       = var.vpn_gateway_sku
            zones                     = ["1", "2", "3"]
            vpn_active_active_enabled = true
            vpn_bgp_enabled           = length([for k, v in var.vpn_connections : v if v.bgp_enabled]) > 0
            vpn_bgp_settings = {
              asn = 65515
            }
            local_network_gateways = local.connectivity_vpn_local_network_gateways
            tags                   = local.connectivity_tags
            ip_configurations = {
              active_active_1 = {
                public_ip = {
                  zones = [1, 2, 3]
                }
              }
              active_active_2 = {
                public_ip = {
                  zones = [1, 2, 3]
                }
              }
            }
          } : null
          subnet_address_prefix                     = var.hub_subnets_aue.gateway_subnet
          route_table_creation_enabled              = true
          route_table_name                          = local.tas_naming_route_tables.hub_gateway
          route_table_bgp_route_propagation_enabled = true
        }
        private_dns_zones = {
          tags                           = local.connectivity_tags
          resource_group_name            = local.tas_custom_rg_names["connectivity.dns-aue"]
          private_link_excluded_zones    = toset(local.connectivity_private_dns_zones_excluded)
          auto_registration_zone_name    = "hub-aue.azure.internal"
          auto_registration_zone_enabled = true
        }
        private_dns_resolver = {
          tags                = local.connectivity_tags
          resource_group_name = local.tas_custom_rg_names["connectivity.dns-aue"]
          outbound_endpoints = length(var.dns_forward_zones) > 0 ? {
            onprem = {
              subnet_name = "DNS_Resolvers_outbound"
              forwarding_ruleset = {
                corp = {
                  name                                        = "frs-onprem-${local.connectivity_naming.dns_resolver_aue}"
                  link_with_outbound_endpoint_virtual_network = true
                  rules                                       = local.connectivity_dns_forwarding_rules
                }
              }
            }
          } : {}
          name                             = local.connectivity_naming.dns_resolver_aue
          ip_address                       = cidrhost(var.hub_subnets_aue.dns_resolver_inbound_subnet, 4)
          default_inbound_endpoint_enabled = true
        }
        location = var.default_location
        hub_virtual_network = {
          tags                 = local.connectivity_tags
          subnets              = local.connectivity_custom_subnets_aue
          name                 = local.connectivity_naming.hub_vnet_aue
          mesh_peering_enabled = false
          address_space        = var.hub_vnet_address_space_aue
        }
        firewall = {
          zones = [
            "1",
            "2",
            "3",
          ]
          tags                  = local.connectivity_tags
          subnet_address_prefix = var.hub_subnets_aue.firewall_subnet
          sku_tier              = var.firewall_sku_tier
          sku_name              = "AZFW_VNet"
          name                  = local.connectivity_naming.firewall_aue
          management_ip_enabled = false
          firewall_policy_id    = "/subscriptions/${local.connectivity_subscription_id_resolved}/resourceGroups/${local.tas_custom_rg_names["connectivity.network-aue"]}/providers/Microsoft.Network/firewallPolicies/${local.connectivity_naming.firewall_policy_aue}"
          default_ip_configuration = {
            public_ip_config = {
              zones = [
                "1",
                "2",
                "3",
              ]
            }
          }
        }
        enabled_resources = {
          virtual_network_gateway_vpn           = var.enable_vpn_gateway
          virtual_network_gateway_express_route = var.enable_expressroute_gateway
          private_dns_zones                     = true
          private_dns_resolver                  = var.enable_dns_resolver
          firewall_policy                       = false
          firewall                              = true
          bastion                               = var.deploy_bastion
        }
        default_parent_id = module.l01-subscription-vending-v2.resource_groups_by_subscription["connectivity"]["network-aue"].id
        bastion = {
          zones = [
            "1",
            "2",
            "3",
          ]
          tunneling_enabled      = var.bastion_sku != "Basic"
          tags                   = local.connectivity_tags
          sku                    = var.bastion_sku
          shareable_link_enabled = false
          scale_units            = var.bastion_scale_units
          name                   = local.connectivity_naming.bastion_aue
          kerberos_enabled       = false
          ip_connect_enabled     = var.bastion_sku != "Basic"
          file_copy_enabled      = var.bastion_sku != "Basic"
          copy_paste_enabled     = true
          bastion_public_ip = {
            zones = [
              "1",
              "2",
              "3",
            ]
            sku               = "Standard"
            allocation_method = "Static"
          }
        }
      }
    }
  )
  enable_telemetry = false
  count            = var.deploy_connectivity ? 1 : 0

  hub_and_spoke_networks_settings = {
    enabled_resources = {
      ddos_protection_plan = var.enable_ddos_protection
    }
  }

  depends_on = [
    module.l01-subscription-vending-v2,
    module.firewall_global_policy,
    module.firewall_child_policy_aue,
    module.firewall_child_policy_ause,
  ]

  providers = {
    azurerm = azurerm.connectivity
  }
}

resource "azurerm_user_assigned_identity" "appgw" {
  tags                = local.connectivity_tags
  resource_group_name = try(module.l01-subscription-vending-v2.resource_groups_by_subscription["connectivity"]["network-aue"].name)
  name                = "id-${var.application_gateway_name}"
  location            = var.default_location
  count               = var.enable_application_gateway && var.deploy_connectivity ? 1 : 0
}

module "application_gateway" {
  source  = "Azure/avm-res-network-applicationgateway/azurerm"
  version = "0.4.3"

  zones                 = var.application_gateway_zones
  waf_configuration     = local.connectivity_waf_configuration
  tags                  = local.connectivity_tags
  ssl_policy            = local.connectivity_appgw_ssl_policy
  ssl_certificates      = length(var.application_gateway_ssl_certificates) > 0 ? var.application_gateway_ssl_certificates : null
  sku                   = var.application_gateway_sku
  resource_group_name   = try(module.l01-subscription-vending-v2.resource_groups_by_subscription["connectivity"]["network-aue"].name)
  request_routing_rules = var.application_gateway_request_routing_rules
  public_ip_name        = "pip-${var.application_gateway_name}"
  probe_configurations  = length(var.application_gateway_health_probes) > 0 ? var.application_gateway_health_probes : null
  name                  = var.application_gateway_name
  lock                  = local.appgw_lock
  location              = var.default_location
  http_listeners        = var.application_gateway_http_listeners
  http2_enable          = true
  frontend_ports        = var.application_gateway_frontend_ports
  frontend_ip_configuration_private = var.application_gateway_enable_private_frontend ? {
    name                          = "private-frontend"
    private_ip_address            = var.application_gateway_private_ip_address
    private_ip_address_allocation = var.application_gateway_private_ip_address != null ? "Static" : "Dynamic"
  } : {}
  force_firewall_policy_association = true
  enable_telemetry                  = false
  create_public_ip                  = true
  count                             = var.enable_application_gateway ? 1 : 0
  backend_http_settings             = var.application_gateway_backend_http_settings
  backend_address_pools             = var.application_gateway_backend_pools
  autoscale_configuration           = var.application_gateway_autoscale

  managed_identities = {
    user_assigned_resource_ids = [
      azurerm_user_assigned_identity.appgw[0].id,
    ]
    system_assigned = false
  }

  gateway_ip_configuration = {
    subnet_id = azurerm_subnet.application_gateway[0].id
    name      = "appGatewayIpConfig"
  }

  diagnostic_settings = {
  }

  depends_on = [
    module.alz_connectivity,
    azurerm_subnet.application_gateway,
    azurerm_user_assigned_identity.appgw,
  ]

  providers = {
    azurerm = azurerm.connectivity
  }
}

resource "azurerm_management_group_policy_assignment" "deploy_diag_settings_law" {
  policy_definition_id = "/providers/Microsoft.Authorization/policySetDefinitions/0884adba-2312-4468-abeb-5422caed1038"
  parameters = jsonencode({
    logAnalytics = {
      value = module.m01_log_analytics[0].id
    }
    resourceTypeList = {
      value = var.sentinel_diagnostic_resource_types
    }
  })
  name                = "deploy-diag-to-law"
  management_group_id = module.management_groups.root_mg_id
  location            = var.default_location
  enforce             = true
  display_name        = "Deploy Diagnostic Settings (securityLogs) to Log Analytics – Sentinel"
  description         = "Auto-deploy diagnostic settings using allLogs category group to Sentinel Log Analytics workspace for security-relevant resources."

  depends_on = [
    module.management_groups,
    module.m01_log_analytics,
  ]

  identity {
    type = "SystemAssigned"
  }
}

resource "azurerm_role_assignment" "diag_policy_log_analytics_contributor" {
  scope                = module.management_groups.root_mg_id
  role_definition_name = "Log Analytics Contributor"
  principal_id         = try(azurerm_management_group_policy_assignment.deploy_diag_settings_law.identity[0].principal_id)
}

resource "azurerm_role_assignment" "diag_policy_monitoring_contributor" {
  scope                = module.management_groups.root_mg_id
  role_definition_name = "Monitoring Contributor"
  principal_id         = try(azurerm_management_group_policy_assignment.deploy_diag_settings_law.identity[0].principal_id)
}

module "private_dns_zone_fabric" {
  source  = "Azure/avm-res-network-privatednszone/azurerm"
  version = "0.3.3"

  virtual_network_links = merge(
    {
      hub_aue = {
        vnetlinkname     = "vnet-link-fabric-hub-aue"
        vnetid           = module.alz_connectivity[0].virtual_network_resource_ids["australiaeast"]
        autoregistration = false
      }
    },
    var.enable_secondary_region ? {
      hub_ase = {
        vnetlinkname     = "vnet-link-fabric-hub-ase"
        vnetid           = module.alz_connectivity[0].virtual_network_resource_ids["australiasoutheast"]
        autoregistration = false
      }
    } : {}
  )
  tags                = local.connectivity_tags
  resource_group_name = try(module.l01-subscription-vending-v2.resource_groups_by_subscription["connectivity"]["dns-aue"].name)
  domain_name         = "privatelink.fabric.microsoft.com"
  count               = var.deploy_connectivity ? 1 : 0

  depends_on = [
    module.alz_connectivity,
  ]

  providers = {
    azurerm = azurerm.connectivity
  }
}

resource "time_sleep" "wait_for_global_policy" {
  depends_on = [
    module.firewall_global_policy,
  ]
  create_duration = "30s"
}

resource "azurerm_subscription_policy_remediation" "diag_settings" {
  subscription_id                = "/subscriptions/${each.value.sub_id}"
  resource_count                 = 50
  policy_definition_reference_id = each.value.ref_id
  policy_assignment_id           = azurerm_management_group_policy_assignment.deploy_diag_settings_law.id
  parallel_deployments           = 10
  name                           = "rem-diag-${each.key}"
  for_each                       = var.enable_remediation ? local.diag_remediation_tasks : {}

  depends_on = [
    module.alz_connectivity,
    module.m01_log_analytics,
    module.m08_diagnostics_storage,
    module.s02-sentinel-v2,
    azurerm_role_assignment.diag_policy_log_analytics_contributor,
    azurerm_role_assignment.diag_policy_monitoring_contributor,
    time_sleep.wait_for_global_policy,
    time_sleep.wait_for_mg_subscription_placement,
  ]
}

resource "time_sleep" "wait_for_child_policies" {
  depends_on = [
    module.firewall_child_policy_aue,
    module.firewall_child_policy_ause,
  ]
  create_duration = "30s"
}

resource "time_sleep" "wait_for_mg_rbac" {
  depends_on = [
    module.management_groups,
    module.policy_definitions,
    module.policy_set_definitions,
  ]
  create_duration = "60s"
}

resource "azurerm_subscription_policy_remediation" "defender_b1" {
  subscription_id      = "/subscriptions/${each.value.sub_id}"
  resource_count       = 50
  policy_assignment_id = local.defender_assignment_ids[each.value.plan_key]
  parallel_deployments = 1
  name                 = "rem-${each.key}"
  for_each             = var.deploy_defender_remediation ? local.defender_remediation_batch_1 : {}

  depends_on = [
    module.policy_assignments,
    time_sleep.wait_for_global_policy,
    time_sleep.wait_for_mg_subscription_placement,
  ]
}

resource "azurerm_subscription_policy_remediation" "defender_b2" {
  subscription_id      = "/subscriptions/${each.value.sub_id}"
  resource_count       = 50
  policy_assignment_id = local.defender_assignment_ids[each.value.plan_key]
  parallel_deployments = 1
  name                 = "rem-${each.key}"
  for_each             = var.deploy_defender_remediation ? local.defender_remediation_batch_2 : {}

  depends_on = [
    azurerm_subscription_policy_remediation.defender_b1,
  ]
}

resource "azurerm_subscription_policy_remediation" "defender_b3" {
  subscription_id      = "/subscriptions/${each.value.sub_id}"
  resource_count       = 50
  policy_assignment_id = local.defender_assignment_ids[each.value.plan_key]
  parallel_deployments = 1
  name                 = "rem-${each.key}"
  for_each             = var.deploy_defender_remediation ? local.defender_remediation_batch_3 : {}

  depends_on = [
    azurerm_subscription_policy_remediation.defender_b2,
  ]
}

resource "azurerm_subscription_policy_remediation" "defender_b4" {
  subscription_id      = "/subscriptions/${each.value.sub_id}"
  resource_count       = 50
  policy_assignment_id = local.defender_assignment_ids[each.value.plan_key]
  parallel_deployments = 1
  name                 = "rem-${each.key}"
  for_each             = var.deploy_defender_remediation ? local.defender_remediation_batch_4 : {}

  depends_on = [
    azurerm_subscription_policy_remediation.defender_b3,
  ]
}

resource "azurerm_subscription_policy_remediation" "defender_b5" {
  subscription_id      = "/subscriptions/${each.value.sub_id}"
  resource_count       = 50
  policy_assignment_id = local.defender_assignment_ids[each.value.plan_key]
  parallel_deployments = 1
  name                 = "rem-${each.key}"
  for_each             = var.deploy_defender_remediation ? local.defender_remediation_batch_5 : {}

  depends_on = [
    azurerm_subscription_policy_remediation.defender_b4,
  ]
}

resource "azurerm_management_lock" "law_monitor_delete" {
  scope      = module.m01_log_analytics_monitor[0].id
  notes      = "Prevent accidental deletion of monitoring LAW."
  name       = "${module.m01_log_analytics_monitor[0].name}-delete"
  lock_level = "CanNotDelete"
  count      = var.deploy_m01_log_analytics_monitor ? 1 : 0

  depends_on = [
    module.m01_log_analytics_monitor,
  ]
}

resource "azurerm_monitor_diagnostic_setting" "vnet_hub_aue" {
  target_resource_id         = try(module.alz_connectivity[0].virtual_network_resource_ids["australiaeast"])
  name                       = "setByPolicy-LogAnalytics-Monitor"
  log_analytics_workspace_id = module.m01_log_analytics_monitor[0].id
  count                      = var.deploy_m01_log_analytics_monitor && var.deploy_connectivity ? 1 : 0

  depends_on = [
    module.m01_log_analytics_monitor,
    module.alz_connectivity,
    azurerm_resource_policy_exemption.vnet_hub_aue_diag_terraform,
  ]

  enabled_log {
    category = "VMProtectionAlerts"
  }

  lifecycle {
    ignore_changes = [
      log_analytics_destination_type,
    ]
  }
}

resource "time_sleep" "wait_for_security_rg" {
  depends_on = [
    module.l01-subscription-vending-v2,
  ]
  create_duration = "60s"
}

resource "azurerm_resource_policy_exemption" "vnet_hub_aue_diag_terraform" {
  resource_id          = try(module.alz_connectivity[0].virtual_network_resource_ids["australiaeast"])
  policy_assignment_id = azurerm_management_group_policy_assignment.deploy_diag_settings_law.id
  name                 = "exempt-vnet-hub-aue-diag-terraform"
  exemption_category   = "Mitigated"
  display_name         = "VNet Hub AUE diag managed by Terraform"
  description          = "Client requires name vNetLogsToLogAnalytics."
  count                = var.deploy_m01_log_analytics_monitor && var.deploy_connectivity ? 1 : 0

  depends_on = [
    module.alz_connectivity,
  ]
}

resource "time_sleep" "wait_for_firewall" {
  depends_on = [
    module.alz_connectivity,
  ]
  create_duration = "60s"
}

resource "azurerm_route" "gateway_subnet" {
  provider = azurerm.connectivity

  route_table_name       = local.tas_naming_route_tables.hub_gateway
  resource_group_name    = local.hub_aue_rg_name
  next_hop_type          = each.value.next_hop_type
  next_hop_in_ip_address = try(module.alz_connectivity[0].firewall_private_ip_addresses["australiaeast"])
  name                   = each.key
  for_each               = var.deploy_connectivity && var.enable_vpn_gateway ? var.hub_gateway_routes : {}
  address_prefix         = each.value.address_prefix

  depends_on = [
    module.alz_connectivity,
  ]
}

module "m01_log_analytics" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//M01-log-analytics-workspace?ref=main"


  workload                      = var.management_project_name
  total_retention_in_days       = var.log_analytics_total_retention_days
  tags                          = local.tags_management
  sku                           = var.log_analytics_sku
  secondary_retention_in_days   = 30
  secondary_location            = var.secondary_location
  retention_in_days             = var.log_analytics_retention_days
  resource_group_name           = try(module.l01-subscription-vending-v2.resource_groups_by_subscription["security"]["sentinel"].name)
  region                        = local.primary_region
  location                      = var.default_location
  instance                      = "01"
  environment                   = var.environment
  enable_table_level_archive    = true
  enable_diagnostic_settings    = var.deploy_m08_diagnostics_storage && var.enable_m01_archive_to_storage
  enable_cross_region_workspace = var.enable_log_analytics_dr
  diagnostic_storage_account_id = var.deploy_m08_diagnostics_storage ? module.m08_diagnostics_storage[0].id : null
  deploy_solutions              = true
  custom_name                   = local.tas_naming_management.log_analytics
  count                         = var.deploy_m01_log_analytics ? 1 : 0

  solutions = [
    {
      publisher = "Microsoft"
      name      = "SecurityInsights"
    },
    {
      publisher = "Microsoft"
      name      = "AzureActivity"
    },
    {
      publisher = "Microsoft"
      name      = "ChangeTracking"
    },
    {
      publisher = "Microsoft"
      name      = "Updates"
    },
    {
      publisher = "Microsoft"
      name      = "VMInsights"
    },
    {
      publisher = "Microsoft"
      name      = "ServiceMap"
    },
    {
      publisher = "Microsoft"
      name      = "AgentHealthAssessment"
    },
  ]

  depends_on = [
    module.l01-subscription-vending-v2,
    module.m08_diagnostics_storage,
  ]

  archive_tables = {
    WindowsEvent                             = 401
    Watchlist                                = 401
    VMProcess                                = 401
    VMConnection                             = 401
    VMComputer                               = 401
    VMBoundPort                              = 401
    Usage                                    = 401
    UrlClickEvents                           = 401
    UpdateSummary                            = 401
    UpdateRunProgress                        = 401
    Update                                   = 401
    ThreatIntelligenceIndicator              = 401
    ThreatIntelObjects                       = 401
    ThreatIntelIndicators                    = 401
    ThreatIntelExportOperation               = 401
    StorageTableLogs                         = 401
    StorageQueueLogs                         = 401
    StorageFileLogs                          = 401
    StorageBlobLogs                          = 401
    SentinelHealth                           = 401
    SentinelBehaviorInfo                     = 401
    SentinelBehaviorEntities                 = 401
    SentinelAudit                            = 401
    SecurityIncident                         = 401
    SecurityEvent                            = 401
    SecurityAlert                            = 401
    QualysKnowledgeBase                      = 401
    ProjectActivity                          = 401
    PowerPlatformDlpActivity                 = 401
    PowerPlatformConnectorActivity           = 401
    PowerPlatformAdminActivity               = 401
    PowerBIActivity                          = 401
    PowerAutomateActivity                    = 401
    PowerAppsActivity                        = 401
    Operation                                = 401
    OktaSystemLogs                           = 401
    OfficeActivity                           = 401
    NetworkSessions                          = 401
    MicrosoftPurviewInformationProtection    = 401
    McasShadowItReporting                    = 401
    LinuxAuditLog                            = 401
    LAQueryLogs                              = 401
    InsightsMetrics                          = 401
    IlumioInsights                           = 401
    IdentityQueryEvents                      = 401
    IdentityLogonEvents                      = 401
    IdentityDirectoryEvents                  = 401
    HuntingBookmark                          = 401
    Heartbeat                                = 401
    HealthStateChangeEvent                   = 401
    GoogleWorkspaceReports                   = 401
    GoogleCloudSCC                           = 401
    GKEScheduler                             = 401
    GKEHPADecision                           = 401
    GKEControllerManager                     = 401
    GKEAudit                                 = 401
    GKEApplication                           = 401
    GKEAPIServer                             = 401
    GCPVPCFlow                               = 401
    GCPResourceManager                       = 401
    GCPNATAudit                              = 401
    GCPNAT                                   = 401
    GCPMonitoring                            = 401
    GCPLoadBalancer                          = 401
    GCPIDS                                   = 401
    GCPIAM                                   = 401
    GCPFirewallLogs                          = 401
    GCPDNS                                   = 401
    GCPComputeEngine                         = 401
    GCPCloudSQL                              = 401
    GCPCloudRun                              = 401
    GCPCDN                                   = 401
    GCPAuditLogs                             = 401
    GCPApigee                                = 401
    FileMaliciousContentInfo                 = 401
    EmailUrlInfo                             = 401
    EmailPostDeliveryEvents                  = 401
    EmailEvents                              = 401
    EmailAttachmentInfo                      = 401
    Dynamics365Activity                      = 401
    DynamicSummary                           = 401
    DnsInventory                             = 401
    DnsEvents                                = 401
    DnsAuditEvents                           = 401
    DeviceTvmSoftwareVulnerabilitiesKB       = 401
    DeviceTvmSoftwareVulnerabilities         = 401
    DeviceTvmSoftwareInventory               = 401
    DeviceTvmSecureConfigurationAssessmentKB = 401
    DeviceTvmSecureConfigurationAssessment   = 401
    DeviceRegistryEvents                     = 401
    DeviceProcessEvents                      = 401
    DeviceNetworkInfo                        = 401
    DeviceNetworkEvents                      = 401
    DeviceLogonEvents                        = 401
    DeviceInfo                               = 401
    DeviceImageLoadEvents                    = 401
    DeviceFileEvents                         = 401
    DeviceFileCertificateInfo                = 401
    DeviceEvents                             = 401
    DataverseActivity                        = 401
    CrowdStrikeVulnerabilities               = 401
    CrowdStrikeIncidents                     = 401
    CrowdStrikeHosts                         = 401
    CrowdStrikeDetections                    = 401
    CrowdStrikeCases                         = 401
    CrowdStrikeAlerts                        = 401
    CopilotActivity                          = 401
    ConfigurationData                        = 401
    ConfigurationChange                      = 401
    ConfidentialWatchlist                    = 401
    ComputerGroup                            = 401
    CommunicationComplianceActivity          = 401
    CommonSecurityLog                        = 401
    CloudAppEvents                           = 401
    CampaignInfo                             = 401
    AzureMetrics                             = 401
    AzureDiagnostics                         = 401
    AzureActivity                            = 401
    AppCenterError                           = 401
    Anomalies                                = 401
    AlertInfo                                = 401
    AlertEvidence                            = 401
    Alert                                    = 401
    AggregatedSecurityAlert                  = 401
    AZFWThreatIntel                          = 401
    AZFWNetworkRuleAggregation               = 401
    AZFWNetworkRule                          = 401
    AZFWNatRuleAggregation                   = 401
    AZFWNatRule                              = 401
    AZFWInternalFqdnResolutionFailure        = 401
    AZFWIdpsSignature                        = 401
    AZFWFlowTrace                            = 401
    AZFWFatFlow                              = 401
    AZFWDnsQuery                             = 401
    AZFWDnsFlowTrace                         = 401
    AZFWApplicationRuleAggregation           = 401
    AZFWApplicationRule                      = 401
    AWSWAF                                   = 401
    AWSVPCFlow                               = 401
    AWSSecurityHubFindings                   = 401
    AWSS3ServerAccess                        = 401
    AWSRoute53Resolver                       = 401
    AWSNetworkFirewallTls                    = 401
    AWSNetworkFirewallFlow                   = 401
    AWSNetworkFirewallAlert                  = 401
    AWSNLBAccessLogs                         = 401
    AWSGuardDuty                             = 401
    AWSELBFlowLogs                           = 401
    AWSCloudWatch                            = 401
    AWSCloudTrail                            = 401
    AWSALBAccessLogs                         = 401
    ASimWebSessionLogs                       = 401
    ASimUserManagementActivityLogs           = 401
    ASimRegistryEventLogs                    = 401
    ASimProcessEventLogs                     = 401
    ASimNetworkSessionLogs                   = 401
    ASimFileEventLogs                        = 401
    ASimDnsActivityLogs                      = 401
    ASimDhcpEventLogs                        = 401
    ASimAuthenticationEventLogs              = 401
    ASimAuditEventLogs                       = 401
    ASimAlertEventLogs                       = 401
    ABAPUserDetails                          = 401
    ABAPTableDataLog                         = 401
    ABAPChangeDocsLog                        = 401
    ABAPAuthorizationDetails                 = 401
    ABAPAuditLog                             = 401
  }

  providers = {
    azurerm = azurerm.security
  }

}

resource "azapi_resource_action" "sentinel_entra_id_protection" {
  provider = azapi.security

  count = local.s02_can_deploy && var.sentinel_data_connectors.entra_id_protection ? 1 : 0

  depends_on = [
    module.s02-sentinel-v2,
    module.m01_log_analytics,
    time_sleep.wait_for_sentinel_rbac,
  ]
  type        = "Microsoft.SecurityInsights/dataConnectors@2024-03-01"
  resource_id = "${module.m01_log_analytics[0].id}/providers/Microsoft.SecurityInsights/dataConnectors/EntraIDProtection"
  method      = "PUT"
  body = {
    kind = "AzureActiveDirectory"
    properties = {
      tenantId = var.root_parent_id
      dataTypes = {
        alerts = {
          state = "Enabled"
        }
      }
    }
  }
}

module "m02_automation_account" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//M02-automation-account?ref=main"


  workload                          = var.management_project_name
  tags                              = local.tags_management
  schedules                         = local.management_default_schedules
  runbooks                          = local.management_default_runbooks
  resource_group_name               = try(module.l01-subscription-vending-v2.resource_groups_by_subscription["management"]["automation"].name)
  region                            = local.primary_region
  public_network_access_enabled     = var.automation_public_access
  log_analytics_workspace_id        = module.m01_log_analytics[0].id
  log_analytics_resource_group_name = module.m01_log_analytics[0].resource_group_name
  location                          = var.default_location
  local_authentication_enabled      = true
  instance                          = "01"
  identity_type                     = "SystemAssigned"
  environment                       = var.environment
  enable_diagnostic_settings        = false
  custom_name                       = local.tas_naming_management.automation_account
  create_la_linked_service          = false
  count                             = local.m02_can_deploy ? 1 : 0

  depends_on = [
    module.m01_log_analytics,
  ]

  providers = {
    azurerm = azurerm.management
  }

}

resource "azurerm_role_assignment" "brainboard_sentinel_contributor" {
  provider = azurerm.security

  scope                = module.m01_log_analytics[0].id
  role_definition_name = "Microsoft Sentinel Contributor"
  principal_type       = "ServicePrincipal"
  principal_id         = var.brainboard_spn_object_id
  count                = local.s02_can_deploy ? 1 : 0

  depends_on = [
    module.m01_log_analytics,
  ]
}

module "m03_action_groups" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//M03-monitor-action-groups?ref=main"


  workload                     = var.management_project_name
  tags                         = local.tags_management
  resource_group_name          = try(module.l01-subscription-vending-v2.resource_groups_by_subscription["management"]["monitoring"].name, "")
  region                       = local.primary_region
  instance                     = "01"
  environment                  = var.environment
  default_webhook_url          = var.default_webhook_url
  default_email_receivers      = var.default_email_receivers
  custom_name                  = local.tas_naming_management.action_group
  create_default_action_groups = var.create_default_action_groups
  count                        = var.deploy_m03_action_groups ? 1 : 0
  action_groups                = var.custom_action_groups

  depends_on = [
    module.l01-subscription-vending-v2,
  ]

  providers = {
    azurerm = azurerm.management
  }

}

module "m04_monitor_alerts" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//M04-monitor-alerts?ref=main"


  workload                           = var.management_project_name
  tags                               = local.tags_management
  subscription_ids                   = local.management_monitored_subscriptions
  severity_action_group_mapping      = var.severity_action_group_mapping
  service_health_alert_config        = var.service_health_alert_config
  resource_health_alert_config       = var.resource_health_alert_config
  resource_group_name                = try(module.l01-subscription-vending-v2.resource_groups_by_subscription["management"]["monitoring"].name, "")
  region                             = local.primary_region
  log_analytics_workspace_id         = module.m01_log_analytics[0].id
  instance                           = "01"
  environment                        = var.environment
  custom_name_prefix                 = var.alerts_custom_name_prefix
  custom_metric_alerts               = var.custom_metric_alerts
  custom_log_query_alerts            = merge(local.platform_log_query_alerts, var.custom_log_query_alerts)
  custom_activity_log_alerts         = var.custom_activity_log_alerts
  create_default_alerts              = var.create_default_alerts
  count                              = local.m04_can_deploy ? 1 : 0
  activity_log_security_alert_config = var.activity_log_security_alert_config
  activity_log_admin_alert_config    = var.activity_log_admin_alert_config
  action_group_ids                   = module.m03_action_groups[0].outputs_for_m04.action_group_ids

  depends_on = [
    module.m01_log_analytics,
    module.m03_action_groups,
  ]

  providers = {
    azurerm = azurerm.management
  }

}

resource "time_sleep" "wait_for_sentinel_rbac" {
  depends_on = [
    azurerm_role_assignment.brainboard_sentinel_contributor,
  ]
  create_duration = "120s"
}

resource "azurerm_storage_account" "tfstate" {
  provider = azurerm.management

  tags = merge(local.tags_management, {
    Purpose   = "TerraformState"
    ManagedBy = "Brainboard"
  })
  resource_group_name             = try(module.l01-subscription-vending-v2.resource_groups_by_subscription["management"]["tfstate"].name, "")
  public_network_access_enabled   = true
  name                            = local.tas_tfstate_storage_name
  min_tls_version                 = "TLS1_2"
  location                        = var.default_location
  https_traffic_only_enabled      = true
  count                           = var.deploy_tfstate_storage ? 1 : 0
  allow_nested_items_to_be_public = false
  account_tier                    = "Standard"
  account_replication_type        = "LRS"
  account_kind                    = "StorageV2"
  access_tier                     = "Hot"

  depends_on = [
    module.l01-subscription-vending-v2,
  ]

  blob_properties {
    versioning_enabled = true

    container_delete_retention_policy {
      days = 7
    }

    delete_retention_policy {
      days = 7
    }
  }

  network_rules {
    ip_rules       = var.brainboard_ips
    default_action = "Deny"

    bypass = [
      "AzureServices",
    ]
  }
}

module "m05_law_diagnostics" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//M05-diagnostic-settings?ref=main"


  target_resource_id             = module.m01_log_analytics[0].id
  tags                           = local.tags_management
  name                           = "diag-${module.m01_log_analytics[0].name}-storage"
  metrics_retention_days         = var.diagnostic_settings_config.metrics_retention_days
  logs_retention_days            = var.diagnostic_settings_config.logs_retention_days
  log_analytics_workspace_id     = module.m01_log_analytics[0].id
  log_analytics_destination_type = null
  count                          = var.enable_diagnostic_settings && var.deploy_m01_log_analytics ? 1 : 0

  depends_on = [
    module.m01_log_analytics,
    module.m08_diagnostics_storage,
  ]

  providers = {
    azurerm = azurerm.management
  }

}

resource "azurerm_storage_container" "tfstate" {
  provider = azurerm.management

  storage_account_id    = azurerm_storage_account.tfstate[0].id
  name                  = "tfstate"
  count                 = var.deploy_tfstate_storage ? 1 : 0
  container_access_type = "private"
}

module "m05_automation_diagnostics" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//M05-diagnostic-settings?ref=main"


  target_resource_id         = module.m02_automation_account[0].id
  tags                       = local.tags_management
  name                       = "diag-${module.m02_automation_account[0].name}"
  metrics_retention_days     = var.diagnostic_settings_config.metrics_retention_days
  logs_retention_days        = var.diagnostic_settings_config.logs_retention_days
  log_analytics_workspace_id = module.m01_log_analytics[0].id
  count                      = 0

  depends_on = [
    module.m02_automation_account,
  ]

  providers = {
    azurerm = azurerm.management
  }

}

module "m05_storage_diagnostics" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//M05-diagnostic-settings?ref=main"


  target_resource_id             = module.m08_diagnostics_storage[0].id
  tags                           = local.tags_management
  name                           = "diag-${module.m08_diagnostics_storage[0].name}"
  metrics_retention_days         = 90
  logs_retention_days            = 90
  log_analytics_workspace_id     = module.m01_log_analytics[0].id
  log_analytics_destination_type = null
  count                          = local.m08_self_diagnostics_can_deploy ? 1 : 0

  enabled_metric_categories = [
    "Transaction",
    "Capacity",
  ]

  depends_on = [
    module.m01_log_analytics,
    module.m08_diagnostics_storage,
  ]

  providers = {
    azurerm = azurerm.management
  }

}

resource "azurerm_management_lock" "law_sentinel_delete" {
  provider = azurerm.security

  scope      = module.m01_log_analytics[0].id
  notes      = "Prevent accidental deletion of Sentinel LAW."
  name       = "${module.m01_log_analytics[0].name}-delete"
  lock_level = "CanNotDelete"
  count      = var.deploy_m01_log_analytics ? 1 : 0
}

module "firewall_global_policy" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//C14-firewall-global-policy"


  threat_intelligence_mode = var.firewall_threat_intel_mode
  tags                     = local.connectivity_tags
  sku                      = var.firewall_sku_tier
  resource_group_name      = try(module.l01-subscription-vending-v2.resource_groups_by_subscription["connectivity"]["network-aue"].name)
  name                     = local.connectivity_naming.firewall_policy_global
  location                 = var.default_location
  idps_mode                = var.firewall_idps_mode
  count                    = var.deploy_connectivity ? 1 : 0

  depends_on = [
    module.l01-subscription-vending-v2,
  ]

  providers = {
    azurerm = azurerm.connectivity
  }

}

module "naming_connectivity_ase" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//F02-naming-TAP?ref=main"


  count = var.deploy_connectivity ? 1 : 0

  tier         = 1
  region       = "asa"
  landing_zone = "cnt"
  environment  = local.tas_environment_code
  customer     = var.root_id
  context2     = "01"
  context1     = "hub"

}

module "naming_connectivity_aue" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//F02-naming-TAP?ref=main"


  count = var.deploy_connectivity ? 1 : 0

  tier         = 1
  region       = "aea"
  landing_zone = "cnt"
  environment  = local.tas_environment_code
  customer     = var.root_id
  context2     = "01"
  context1     = "hub"

}

module "naming_connectivity_global" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//F02-naming-TAP?ref=main"


  count = var.deploy_connectivity ? 1 : 0

  tier         = 1
  region       = "gbl"
  landing_zone = "cnt"
  environment  = local.tas_environment_code
  customer     = var.root_id
  context2     = "01"
  context1     = "hub"

}

module "m05_blob_diagnostics" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//M05-diagnostic-settings?ref=main"


  target_resource_id             = "${module.m08_diagnostics_storage[0].id}/blobServices/default"
  tags                           = local.tags_management
  name                           = "diag-${module.m08_diagnostics_storage[0].name}-blob"
  metrics_retention_days         = 90
  logs_retention_days            = 90
  log_analytics_workspace_id     = module.m01_log_analytics[0].id
  log_analytics_destination_type = null
  count                          = local.m08_self_diagnostics_can_deploy ? 1 : 0

  enabled_metric_categories = [
    "Transaction",
    "Capacity",
  ]

  enabled_log_categories = [
    "StorageRead",
    "StorageWrite",
    "StorageDelete",
  ]

  depends_on = [
    module.m01_log_analytics,
    module.m08_diagnostics_storage,
  ]

  providers = {
    azurerm = azurerm.management
  }

}

module "m05_connectivity_diagnostics" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//M05-diagnostic-settings?ref=main"


  target_resource_id         = each.value.target_resource_id
  tags                       = local.common_tags
  storage_account_id         = each.value.storage_account_id
  name                       = "${each.value.name}-storage"
  metrics_retention_days     = 90
  logs_retention_days        = 90
  log_analytics_workspace_id = module.m01_log_analytics[0].id
  for_each                   = local.connectivity_diagnostics
  enabled_metric_categories  = each.value.metric_categories
  enabled_log_categories     = each.value.log_categories

  depends_on = [
    module.alz_connectivity,
    module.m01_log_analytics,
    module.m08_diagnostics_storage,
  ]

  providers = {
    azurerm = azurerm.connectivity
  }

}

resource "azurerm_route_table" "fw_mgmt_aue" {
  provider = azurerm.connectivity

  tags                          = local.connectivity_tags
  resource_group_name           = try(module.l01-subscription-vending-v2.resource_groups_by_subscription["connectivity"]["network-aue"].name)
  name                          = "rt-fw-mgmt-australiaeast-001"
  location                      = var.default_location
  count                         = var.deploy_connectivity && var.enable_fw_management_subnet ? 1 : 0
  bgp_route_propagation_enabled = false

  depends_on = [
    module.l01-subscription-vending-v2,
  ]
}

module "client_client_dev" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//ClientLZ-v3?ref=main"


  subnets                        = try(var.spokes["dev"].subnets, {})
  root_id                        = var.root_id
  location                       = var.default_location
  hub_vnet_name                  = local.spoke_common.hub_vnet_name
  hub_vnet_id                    = local.spoke_common.hub_vnet_id
  hub_resource_group_name        = local.spoke_common.hub_resource_group_name
  firewall_private_ip            = local.spoke_common.firewall_private_ip
  environment_name               = try(var.spokes["dev"].environment, "Development")
  environment_key                = "dev"
  enable_hub_peering             = var.deploy_connectivity
  count                          = var.deploy_spokes ? 1 : 0
  client_prefix                  = var.root_id
  client_name                    = var.root_name
  address_space                  = try(var.spokes["dev"].address_space, [])
  enable_vnet_flow_logs          = var.deploy_spoke_vnet_flow_logs
  flow_logs_storage_account_id   = var.deploy_spoke_vnet_flow_logs ? azurerm_storage_account.flow_logs[0].id : ""
  enable_traffic_analytics       = var.flow_logs_enable_traffic_analytics
  log_analytics_workspace_id     = try(module.m01_log_analytics[0].id, "")
  log_analytics_workspace_region = var.default_location
  log_analytics_workspace_guid   = try(module.m01_log_analytics[0].workspace_id, null)
  deploy_resource_locks          = var.deploy_resource_lock

  providers = {
    azurerm       = azurerm.client_dev
    azurerm.hub   = azurerm.connectivity
    azurerm.spoke = azurerm.client_dev
  }

}

module "policy_definitions" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//G01-policy-definitions_v2?ref=main"


  required_tags              = var.required_tags
  management_group_id        = module.management_groups.root_mg_id
  log_retention_days         = var.log_retention_days
  log_analytics_workspace_id = var.log_analytics_workspace_id
  law_total_retention_days   = var.law_total_retention_days
  expensive_resource_types   = var.expensive_resource_types
  enable_security_policies   = var.enable_security_policies
  enable_network_policies    = var.enable_network_policies
  enable_monitoring_policies = var.enable_monitoring_policies
  enable_lifecycle_policies  = var.enable_lifecycle_policies
  enable_cost_policies       = var.enable_cost_policies
  enable_backup_policies     = var.enable_backup_policies
  deploy_caf_policies        = var.deploy_caf_policies
  denied_resource_types      = var.denied_resource_types
  custom_policy_definitions  = var.custom_policy_definitions
  allowed_vm_skus_sandbox    = var.allowed_vm_skus_sandbox
  allowed_regions            = var.allowed_regions

  depends_on = [
    time_sleep.wait_for_policy_rbac,
  ]

}

module "policy_set_definitions" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//G02-policy-set-definitions_V2?ref=main"


  required_tags                    = var.required_tags
  policy_definition_ids            = module.policy_definitions.policy_definition_ids
  management_group_id              = module.management_groups.root_mg_id
  log_retention_days               = var.log_retention_days
  log_analytics_workspace_id       = var.log_analytics_workspace_id
  include_vm_insights              = var.include_vm_insights
  include_nist_initiative          = var.include_nist_initiative
  include_iso27001_initiative      = var.include_iso27001_initiative
  include_azure_security_benchmark = var.include_azure_security_benchmark
  expensive_resource_types         = var.expensive_resource_types
  deploy_waf_policies              = var.deploy_waf_policies
  deploy_security_initiative       = var.deploy_security_initiative
  deploy_network_initiative        = var.deploy_network_initiative
  deploy_monitoring_initiative     = var.deploy_monitoring_initiative
  deploy_identity_initiative       = var.deploy_identity_initiative
  deploy_governance_initiative     = var.deploy_governance_initiative
  deploy_cost_initiative           = var.deploy_cost_initiative
  deploy_caf_initiatives           = var.deploy_caf_initiatives
  deploy_backup_initiative         = var.deploy_backup_initiative
  deploy_archetype_initiatives     = var.deploy_archetype_initiatives
  custom_policy_set_definitions    = var.custom_policy_set_definitions
  builtin_policy_ids               = module.policy_definitions.builtin_policy_ids
  builtin_initiative_ids           = module.policy_definitions.builtin_initiative_ids
  archetypes_to_deploy             = var.archetypes_to_deploy
  allowed_vm_skus_sandbox          = var.allowed_vm_skus_sandbox
  allowed_regions                  = var.allowed_regions

  depends_on = [
    module.policy_definitions,
    time_sleep.wait_for_rbac_propagation,
  ]

}

module "m05_management_diagnostics" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//M05-diagnostic-settings?ref=main"


  target_resource_id        = each.value.target_resource_id
  tags                      = local.tags_management
  storage_account_id        = each.value.storage_account_id
  name                      = "${each.value.name}-storage"
  metrics_retention_days    = 90
  logs_retention_days       = 90
  for_each                  = local.management_diagnostics
  enabled_metric_categories = each.value.metric_categories
  enabled_log_categories    = each.value.log_categories

  depends_on = [
    module.m01_log_analytics,
    module.m02_automation_account,
    module.m08_diagnostics_storage,
  ]

  providers = {
    azurerm = azurerm.management
  }

}

module "m06_update_management" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//M06-update-management_v2?ref=main"


  workload                      = var.management_project_name
  vm_assignments                = var.vm_assignments
  tags                          = local.tags_management
  resource_group_name           = try(module.l01-subscription-vending-v2.resource_groups_by_subscription["management"]["monitoring"].name, "")
  region                        = local.primary_region
  maintenance_configurations    = var.maintenance_configurations
  log_analytics_workspace_id    = var.deploy_m01_log_analytics ? module.m01_log_analytics[0].id : null
  location                      = var.default_location
  instance                      = var.management_instance
  environment                   = var.environment
  dynamic_scope_assignments     = var.dynamic_scope_assignments
  default_timezone              = var.default_timezone
  default_target_locations      = var.update_target_locations
  custom_name_prefix            = var.update_management_custom_name_prefix
  create_default_windows_config = var.create_default_windows_config
  create_default_linux_config   = var.create_default_linux_config
  count                         = var.deploy_m06_update_management ? 1 : 0
  action_group_ids = var.deploy_m03_action_groups ? {
    critical = module.m03_action_groups[0].action_group_ids["critical"]
    warning  = module.m03_action_groups[0].action_group_ids["warning"]
    info     = module.m03_action_groups[0].action_group_ids["info"]
  } : {}

  depends_on = [
    module.l01-subscription-vending-v2,
    module.m01_log_analytics,
    module.m03_action_groups,
  ]

  providers = {
    azurerm = azurerm.management
  }

}

module "m08_diagnostics_storage" {
  source = "git::https://github.com/samirbelkessa/terraform-modules//M08-diagnostics-storage-account?ref=main"

  workload                               = var.management_project_name
  tags                                   = local.tags_management
  shared_access_key_enabled              = var.diagnostics_storage_shared_access_key_enabled
  resource_group_name                    = try(module.l01-subscription-vending-v2.resource_groups_by_subscription["management"]["monitoring"].name, "")
  replication_type                       = var.diagnostics_storage_replication_type
  region                                 = local.primary_region
  public_network_access_enabled          = var.diagnostics_storage_public_network_access
  network_rules                          = var.diagnostics_storage_network_rules
  location                               = var.default_location
  lifecycle_rules                        = var.diagnostics_storage_lifecycle_rules
  instance                               = "01"
  infrastructure_encryption_enabled      = var.diagnostics_storage_infrastructure_encryption
  https_traffic_only_enabled             = true
  environment                            = var.environment
  enable_versioning                      = var.diagnostics_storage_versioning_enabled
  enable_lifecycle_management            = var.diagnostics_storage_enable_lifecycle
  enable_change_feed                     = var.diagnostics_storage_change_feed_enabled
  default_to_oauth_authentication        = true
  default_lifecycle_tier_to_cool_days    = var.diagnostics_storage_tier_to_cool_days
  default_lifecycle_tier_to_archive_days = var.diagnostics_storage_tier_to_archive_days
  default_lifecycle_delete_days          = var.diagnostics_storage_delete_days
  custom_name                            = local.tas_naming_management.storage_account
  create_default_containers              = var.diagnostics_storage_create_default_containers
  count                                  = var.deploy_m08_diagnostics_storage ? 1 : 0
  container_soft_delete_retention_days   = var.diagnostics_storage_container_retention_days
  change_feed_retention_in_days          = var.diagnostics_storage_change_feed_retention_days
  blob_soft_delete_retention_days        = var.diagnostics_storage_blob_retention_days
  allow_nested_items_to_be_public        = false
  additional_containers                  = var.diagnostics_storage_additional_containers
  account_tier                           = var.diagnostics_storage_account_tier
  account_kind                           = var.diagnostics_storage_account_kind
  access_tier                            = var.diagnostics_storage_access_tier

  depends_on = [
    module.l01-subscription-vending-v2,
  ]

  providers = {
    azurerm = azurerm.management
  }
}

resource "azurerm_route" "fw_mgmt_default_internet" {
  provider = azurerm.connectivity

  route_table_name    = azurerm_route_table.fw_mgmt_aue[0].name
  resource_group_name = azurerm_route_table.fw_mgmt_aue[0].resource_group_name
  next_hop_type       = "Internet"
  name                = "default-internet"
  count               = var.deploy_connectivity && var.enable_fw_management_subnet ? 1 : 0
  address_prefix      = "0.0.0.0/0"
}

module "m08_diagnostics_storage_ase" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//M08-diagnostics-storage-account?ref=main"


  workload                               = var.management_project_name
  tags                                   = local.tags_management
  shared_access_key_enabled              = var.diagnostics_storage_shared_access_key_enabled
  resource_group_name                    = try(module.l01-subscription-vending-v2.resource_groups_by_subscription["management"]["monitoring"].name, "")
  replication_type                       = "LRS"
  region                                 = "asa"
  public_network_access_enabled          = var.diagnostics_storage_public_network_access
  network_rules                          = var.diagnostics_storage_network_rules
  location                               = var.secondary_location
  lifecycle_rules                        = var.diagnostics_storage_lifecycle_rules
  instance                               = "01"
  infrastructure_encryption_enabled      = var.diagnostics_storage_infrastructure_encryption
  https_traffic_only_enabled             = true
  environment                            = var.environment
  enable_versioning                      = var.diagnostics_storage_versioning_enabled
  enable_lifecycle_management            = var.diagnostics_storage_enable_lifecycle
  enable_change_feed                     = var.diagnostics_storage_change_feed_enabled
  default_to_oauth_authentication        = true
  default_lifecycle_tier_to_cool_days    = var.diagnostics_storage_tier_to_cool_days
  default_lifecycle_tier_to_archive_days = var.diagnostics_storage_tier_to_archive_days
  default_lifecycle_delete_days          = var.diagnostics_storage_delete_days
  custom_name                            = try(module.naming_management_ase.storage_account.name_unique)
  create_default_containers              = var.diagnostics_storage_create_default_containers
  count                                  = var.deploy_m08_diagnostics_storage_ase && var.enable_secondary_region ? 1 : 0
  container_soft_delete_retention_days   = var.diagnostics_storage_container_retention_days
  change_feed_retention_in_days          = var.diagnostics_storage_change_feed_retention_days
  blob_soft_delete_retention_days        = var.diagnostics_storage_blob_retention_days
  allow_nested_items_to_be_public        = false
  additional_containers                  = var.diagnostics_storage_additional_containers
  account_tier                           = var.diagnostics_storage_account_tier
  account_kind                           = var.diagnostics_storage_account_kind
  access_tier                            = var.diagnostics_storage_access_tier

  depends_on = [
    module.l01-subscription-vending-v2,
  ]

  providers = {
    azurerm = azurerm.management
  }

}

module "m01_log_analytics_monitor" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//M01-log-analytics-workspace?ref=main"


  workload                      = var.management_project_name
  total_retention_in_days       = var.log_analytics_total_retention_days
  tags                          = local.tags_management
  sku                           = var.log_analytics_sku
  secondary_retention_in_days   = 30
  secondary_location            = var.secondary_location
  retention_in_days             = var.log_analytics_retention_days
  resource_group_name           = try(module.l01-subscription-vending-v2.resource_groups_by_subscription["management"]["monitoring"].name, "")
  region                        = local.primary_region
  location                      = var.default_location
  instance                      = "01"
  environment                   = var.environment
  enable_table_level_archive    = true
  enable_diagnostic_settings    = false
  enable_cross_region_workspace = false
  deploy_solutions              = true
  custom_name                   = local.tas_naming_management.log_analytics_monitor
  count                         = var.deploy_m01_log_analytics_monitor ? 1 : 0

  solutions = [
    {
      publisher = "Microsoft"
      name      = "AzureActivity"
    },
    {
      publisher = "Microsoft"
      name      = "VMInsights"
    },
    {
      publisher = "Microsoft"
      name      = "ServiceMap"
    },
    {
      publisher = "Microsoft"
      name      = "AgentHealthAssessment"
    },
    {
      publisher = "Microsoft"
      name      = "ChangeTracking"
    },
  ]

  depends_on = [
    module.l01-subscription-vending-v2,
  ]

  archive_tables = {
    VMProcess           = 401
    VMConnection        = 401
    VMComputer          = 401
    VMBoundPort         = 401
    Usage               = 401
    Perf                = 401
    Operation           = 401
    LAQueryLogs         = 401
    InsightsMetrics     = 401
    Heartbeat           = 401
    ConfigurationData   = 401
    ConfigurationChange = 401
    AzureMetrics        = 401
    AzureDiagnostics    = 401
    AzureActivity       = 401
  }

  providers = {
    azurerm = azurerm.management
  }

}

module "m05_law_monitor_diagnostics" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//M05-diagnostic-settings?ref=main"


  target_resource_id     = module.m01_log_analytics_monitor[0].id
  tags                   = local.tags_management
  storage_account_id     = module.m08_diagnostics_storage[0].id
  name                   = "diag-${module.m01_log_analytics_monitor[0].name}-storage"
  metrics_retention_days = var.diagnostic_settings_config.metrics_retention_days
  logs_retention_days    = var.diagnostic_settings_config.logs_retention_days
  count                  = var.enable_diagnostic_settings && var.deploy_m01_log_analytics_monitor && var.deploy_m08_diagnostics_storage ? 1 : 0

  depends_on = [
    module.m01_log_analytics_monitor,
    module.m08_diagnostics_storage,
  ]

  providers = {
    azurerm = azurerm.management
  }

}

module "hub_to_hub_peering" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//L03-Hub-Peering?ref=main"


  vnet_name_reverse      = local.hub_ause_vnet_name
  vnet_name_forward      = local.hub_aue_vnet_name
  rg_name_reverse        = local.hub_ause_rg_name
  rg_name_forward        = local.hub_aue_rg_name
  remote_vnet_id_reverse = try(module.alz_connectivity[0].virtual_network_resource_ids["australiaeast"])
  remote_vnet_id_forward = try(module.alz_connectivity[0].virtual_network_resource_ids["australiasoutheast"])
  peering_name_reverse   = "${local.hub_ause_vnet_name}-to-${local.hub_aue_vnet_name}"
  peering_name_forward   = "${local.hub_aue_vnet_name}-to-${local.hub_ause_vnet_name}"
  count                  = var.deploy_connectivity && var.enable_secondary_region ? 1 : 0
  allow_gateway_transit  = false

  depends_on = [
    module.alz_connectivity,
  ]

  providers = {
    azurerm = azurerm.connectivity
  }

}

module "l01-subscription-vending-v2" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//L01-subscription-vending?ref=main"


  subscriptions          = var.subscriptions
  root_id                = var.root_id
  resource_groups        = local.effective_connectivity_resource_groups
  management_group_ids   = module.management_groups.all_mg_ids
  invoice_section_name   = var.invoice_section_name
  existing_subscriptions = local.all_existing_subscriptions
  enable_tas_naming      = true
  deployment_mode        = var.deployment_mode
  default_location       = var.default_location
  customer_name          = var.customer_name
  custom_rg_names        = local.tas_custom_rg_names
  billing_type           = var.billing_type
  billing_profile_name   = var.billing_profile_name
  billing_account_name   = var.billing_account_name

  depends_on = [
    module.management_groups,
  ]

}

resource "azurerm_storage_account" "flow_logs" {
  provider = azurerm.management

  tags                            = local.tags_management
  resource_group_name             = try(module.l01-subscription-vending-v2.resource_groups_by_subscription["management"]["monitoring"].name, var.flow_logs_storage_account_rg)
  public_network_access_enabled   = false
  name                            = local.tas_flow_logs_storage_name
  min_tls_version                 = "TLS1_2"
  location                        = var.default_location
  https_traffic_only_enabled      = true
  count                           = (var.deploy_hub_vnet_flow_log || var.deploy_spoke_vnet_flow_logs) ? 1 : 0
  allow_nested_items_to_be_public = false
  account_tier                    = "Standard"
  account_replication_type        = "LRS"
  account_kind                    = "StorageV2"

  depends_on = [
    module.l01-subscription-vending-v2,
  ]
}

resource "azurerm_network_watcher_flow_log" "hub_aue" {
  provider = azurerm.connectivity

  target_resource_id   = try(module.alz_connectivity[0].virtual_network_resource_ids["australiaeast"])
  tags                 = local.connectivity_tags
  storage_account_id   = azurerm_storage_account.flow_logs[0].id
  resource_group_name  = data.azurerm_network_watcher.connectivity_aue[0].resource_group_name
  network_watcher_name = data.azurerm_network_watcher.connectivity_aue[0].name
  name                 = "${try(module.naming_connectivity_aue[0].base_prefix, "")}nwflhub0"
  location             = var.default_location
  enabled              = true
  count                = var.deploy_hub_vnet_flow_log && var.deploy_connectivity ? 1 : 0

  depends_on = [
    module.alz_connectivity,
  ]

  retention_policy {
    enabled = true
    days    = var.flow_logs_retention_days
  }

  dynamic "traffic_analytics" {
    for_each = var.flow_logs_enable_traffic_analytics ? [1] : []
    content {
      enabled               = true
      workspace_id          = try(module.m01_log_analytics[0].workspace_id, null)
      workspace_region      = var.default_location
      workspace_resource_id = try(module.m01_log_analytics[0].id, null)
      interval_in_minutes   = 10
    }
  }
}

module "m10_lighthouse" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//M10-lighthouse?ref=main"


  subscription_ids        = local.lighthouse_all_subscription_ids
  msp_offer_name          = var.lighthouse_msp_offer_name
  msp_offer_description   = var.lighthouse_msp_offer_description
  managing_tenant_id      = var.lighthouse_managing_tenant_id
  enable_lighthouse       = var.enable_lighthouse
  eligible_authorizations = var.lighthouse_eligible_authorizations
  authorizations          = var.lighthouse_authorizations

}

module "firewall_child_policy_ause" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//C14-firewall-global-policy?ref=main"


  threat_intelligence_mode = var.firewall_threat_intel_mode
  tags                     = local.connectivity_tags
  sku                      = var.firewall_sku_tier
  resource_group_name      = try(module.l01-subscription-vending-v2.resource_groups_by_subscription["connectivity"]["network-aue"].name)
  name                     = local.connectivity_naming.firewall_policy_ause
  location                 = var.default_location
  idps_mode                = var.firewall_idps_mode
  count                    = var.deploy_connectivity && var.enable_secondary_region ? 1 : 0
  base_policy_id           = module.firewall_global_policy[0].id

  depends_on = [
    module.l01-subscription-vending-v2,
    module.firewall_global_policy,
    time_sleep.wait_for_global_policy,
  ]

  providers = {
    azurerm = azurerm.connectivity
  }

}

module "firewall_child_policy_aue" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//C14-firewall-global-policy?ref=main"


  threat_intelligence_mode          = var.firewall_threat_intel_mode
  tags                              = local.connectivity_tags
  sku                               = var.firewall_sku_tier
  resource_group_name               = try(module.l01-subscription-vending-v2.resource_groups_by_subscription["connectivity"]["network-aue"].name)
  name                              = local.connectivity_naming.firewall_policy_aue
  location                          = var.default_location
  idps_mode                         = var.firewall_idps_mode
  dns_proxy_enabled                 = true
  count                             = var.deploy_connectivity ? 1 : 0
  base_policy_id                    = module.firewall_global_policy[0].id
  auto_learn_private_ranges_enabled = true

  depends_on = [
    module.firewall_global_policy,
  ]

  providers = {
    azurerm = azurerm.connectivity
  }

}

resource "azurerm_management_lock" "dcr_windows_security_events" {
  scope      = try(module.m07_data_collection_rules_security[0].dcr_ids["${local.security_dcr_name_prefix}-windowsSecurityEvents"])
  notes      = "Prevent accidental deletion of Windows Security Events DCR."
  name       = "${module.m07_data_collection_rules_security[0].dcr_names["${local.security_dcr_name_prefix}-windowsSecurityEvents"]}-delete"
  lock_level = "CanNotDelete"
  count      = local.m07_can_deploy ? 1 : 0
}

resource "azurerm_management_lock" "dcr_windows_security_events_custom" {
  scope      = try(module.m07_data_collection_rules_security[0].dcr_ids["${local.security_dcr_name_prefix}-WindowSecurityEvents-Custom"])
  notes      = "Prevent accidental deletion of Windows Security Events Custom DCR."
  name       = "${module.m07_data_collection_rules_security[0].dcr_names["${local.security_dcr_name_prefix}-WindowSecurityEvents-Custom"]}-delete"
  lock_level = "CanNotDelete"
  count      = local.m07_can_deploy ? 1 : 0
}

module "bastion_nsg_aue" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//S03-Bastion-NSG?ref=main"


  tags                = local.connectivity_tags
  resource_group_name = try(module.l01-subscription-vending-v2.resource_groups_by_subscription["connectivity"]["network-aue"].name)
  nsg_name            = try(module.naming_bastion_nsg_aue[0].network_security_group.name)
  location            = local.primary_location
  create_association  = false
  count               = var.deploy_connectivity && var.deploy_bastion ? 1 : 0

  providers = {
    azurerm = azurerm.connectivity
  }

}

module "policy_assignments" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//G03-policy-assignments?ref=main"


  subscription_assignments   = var.subscription_assignments
  role_definition_ids        = var.role_definition_ids
  resource_group_assignments = var.resource_group_assignments
  required_tags              = var.required_tags
  management_group_assignments = merge(
    var.management_group_assignments,
    local.ama_dcr_policy_assignments,
    local.law_table_retention_assignment
  )
  log_analytics_workspace_id   = try(module.m01_log_analytics[0].id, "")
  deploy_deny_resource_types   = var.deploy_deny_resource_types
  deploy_defender_remediation  = false
  deploy_defender_for_cloud    = var.deploy_defender_for_cloud
  deploy_caf_assignments       = var.deploy_caf_assignments
  defender_plans               = var.defender_plans
  defender_management_group_id = module.management_groups.root_mg_id
  default_location             = var.default_location
  create_role_assignments      = var.create_role_assignments
  count                        = var.deploy_policy_assignments ? 1 : 0
  caf_initiative_ids           = module.policy_set_definitions.all_initiative_ids
  caf_builtin_initiative_ids   = module.policy_set_definitions.builtin_initiatives_for_assignment
  allowed_regions              = var.allowed_regions

  depends_on = [
    module.policy_set_definitions,
    time_sleep.wait_for_rbac_propagation,
    time_sleep.wait_for_mg_rbac,
  ]

  custom_defender_policy_ids = {
    api = module.policy_definitions.policy_definition_ids["deploy-defender-for-api"]
    ai  = module.policy_definitions.policy_definition_ids["deploy-defender-for-ai"]
  }

  caf_management_groups = {
    sandbox        = module.management_groups.sandbox_mg_id
    root           = module.management_groups.root_mg_id
    platform       = module.management_groups.platform_mg_id
    online_prod    = module.management_groups.online_prod_mg_id
    online_nonprod = module.management_groups.online_nonprod_mg_id
    management     = module.management_groups.management_mg_id
    landing_zones  = module.management_groups.landing_zones_mg_id
    identity       = module.management_groups.identity_mg_id
    decommissioned = module.management_groups.decommissioned_mg_id
    corp_prod      = module.management_groups.corp_prod_mg_id
    corp_nonprod   = module.management_groups.corp_nonprod_mg_id
    connectivity   = module.management_groups.connectivity_mg_id
  }

}

module "policy_exemptions" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//G04-Policy-exemptions?ref=main"


  subscription_exemptions        = var.subscription_exemptions
  sandbox_management_group_id    = module.management_groups.sandbox_mg_id
  resource_group_exemptions      = var.resource_group_exemptions
  resource_exemptions            = var.resource_exemptions
  require_expiration_for_waivers = var.require_expiration_for_waivers
  max_waiver_duration_days       = var.max_waiver_duration_days
  management_group_exemptions    = var.management_group_exemptions
  enable_sandbox_exemptions      = var.enable_sandbox_exemptions
  enable_brownfield_exemptions   = var.enable_brownfield_exemptions
  count                          = var.deploy_exemptions ? 1 : 0
  brownfield_subscriptions       = var.brownfield_subscriptions
  brownfield_resource_groups     = var.brownfield_resource_groups
  brownfield_migration_end_date  = var.brownfield_migration_end_date

  sandbox_exempted_policy_assignments = [
  ]

  depends_on = [
    module.policy_assignments,
  ]

}

resource "azurerm_management_group_policy_assignment" "deploy_sub_activity_logs" {
  policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/2465583e-4e78-4c15-b6be-a36cbc7c8b0f"
  parameters = jsonencode({
    logAnalytics = {
      value = module.m01_log_analytics_monitor[0].id
    }
    effect = {
      value = "DeployIfNotExists"
    }
    logsEnabled = {
      value = "True"
    }
  })
  name                = "deploy-sub-actlogs-law"
  management_group_id = module.management_groups.root_mg_id
  location            = var.default_location
  enforce             = true
  display_name        = "Configure Azure Activity logs to stream to Monitoring LAW"
  description         = "Deploys diagnostic settings for Azure Activity to stream subscription audit logs to the Monitoring Log Analytics workspace for operational monitoring."
  count               = var.enable_subscription_diagnostics && var.deploy_m01_log_analytics_monitor ? 1 : 0

  depends_on = [
    module.management_groups,
    module.m01_log_analytics_monitor,
  ]

  identity {
    type = "SystemAssigned"
  }
}

resource "azurerm_role_assignment" "sub_activity_logs_log_analytics_contributor" {
  scope                = module.management_groups.root_mg_id
  role_definition_name = "Log Analytics Contributor"
  principal_id         = try(azurerm_management_group_policy_assignment.deploy_sub_activity_logs[0].identity[0].principal_id, "")
  count                = var.enable_subscription_diagnostics && var.deploy_m01_log_analytics_monitor ? 1 : 0
}

resource "azurerm_role_assignment" "sub_activity_logs_monitoring_contributor" {
  scope                = module.management_groups.root_mg_id
  role_definition_name = "Monitoring Contributor"
  principal_id         = try(azurerm_management_group_policy_assignment.deploy_sub_activity_logs[0].identity[0].principal_id, "")
  count                = var.enable_subscription_diagnostics && var.deploy_m01_log_analytics_monitor ? 1 : 0
}

module "naming_management" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//F02-naming-TAP?ref=main"


  tier         = 1
  region       = "aea"
  landing_zone = "mgt"
  environment  = local.tas_environment_code
  customer     = var.root_id
  context2     = "01"
  context1     = "sentinel"

}

resource "azurerm_subscription_policy_remediation" "sub_activity_logs" {
  subscription_id      = "/subscriptions/${each.value}"
  resource_count       = 1
  policy_assignment_id = azurerm_management_group_policy_assignment.deploy_sub_activity_logs[0].id
  parallel_deployments = 1
  name                 = "rem-sub-actlogs-${each.key}"
  for_each = var.enable_subscription_diagnostics && var.deploy_m01_log_analytics_monitor && var.enable_remediation ? merge(
    {
      security   = local.security_subscription_id
      management = local.management_subscription_id
    },
    var.deploy_connectivity ? {
      connectivity = local.connectivity_subscription_id
    } : {},
    var.deploy_spokes ? {
      for k, v in var.spoke_subscription_ids :
      "client_${k}" => v
    } : {},
  ) : {}

  depends_on = [
    azurerm_role_assignment.sub_activity_logs_log_analytics_contributor,
    azurerm_role_assignment.sub_activity_logs_monitoring_contributor,
    module.m01_log_analytics_monitor,
  ]
}

module "naming_rg_cnt_network_aue" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//F02-naming-TAP?ref=main"


  tier         = 1
  region       = "aea"
  landing_zone = "cnt"
  environment  = local.tas_environment_code
  customer     = var.root_id
  context2     = "01"
  context1     = "network"

}

module "naming_security" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//F02-naming-TAP?ref=main"


  tier         = 1
  region       = "aea"
  landing_zone = "sec"
  environment  = local.tas_environment_code
  customer     = var.root_id
  context2     = "01"
  context1     = "sec"

}

module "naming_identity" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//F02-naming-TAP?ref=main"


  tier         = 1
  region       = "aea"
  landing_zone = "idt"
  environment  = local.tas_environment_code
  customer     = var.root_id
  context2     = "01"
  context1     = "id"

}

data "azurerm_network_watcher" "connectivity_aue" {
  provider = azurerm.connectivity

  resource_group_name = "NetworkWatcherRG"
  name                = "NetworkWatcher_${var.default_location}"
  count               = var.deploy_hub_vnet_flow_log && var.deploy_connectivity ? 1 : 0

  depends_on = [
    module.alz_connectivity,
  ]
}

module "naming_rg_cnt_network_ase" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//F02-naming-TAP?ref=main"


  tier         = 1
  region       = "asa"
  landing_zone = "cnt"
  environment  = local.tas_environment_code
  customer     = var.root_id
  context2     = "01"
  context1     = "net"

}

module "naming_rg_cnt_dns_aue" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//F02-naming-TAP?ref=main"


  tier         = 1
  region       = "aea"
  landing_zone = "cnt"
  environment  = local.tas_environment_code
  customer     = var.root_id
  context2     = "01"
  context1     = "dns"

}

resource "time_sleep" "wait_for_rbac_propagation" {
  create_duration = "120s"
}

module "naming_rg_cnt_dns_ase" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//F02-naming-TAP?ref=main"


  tier         = 1
  region       = "asa"
  landing_zone = "cnt"
  environment  = local.tas_environment_code
  customer     = var.root_id
  context2     = "01"
  context1     = "dns"

}

resource "time_sleep" "wait_for_policy_rbac" {
  depends_on = [
    module.l01-subscription-vending-v2,
    module.management_groups,
  ]
  create_duration = "120s"
}

module "naming_rg_cnt_monitoring" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//F02-naming-TAP?ref=main"


  tier         = 1
  region       = "aea"
  landing_zone = "cnt"
  environment  = local.tas_environment_code
  customer     = var.root_id
  context2     = "01"
  context1     = "mon"

}

module "naming_rg_mgt_monitoring" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//F02-naming-TAP?ref=main"


  tier         = 1
  region       = "aea"
  landing_zone = ""
  environment  = local.tas_environment_code
  customer     = var.root_id
  context2     = "01"
  context1     = "management"

}

module "naming_rg_mgt_automation" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//F02-naming-TAP?ref=main"


  tier         = 1
  region       = "aea"
  landing_zone = "mgt"
  environment  = local.tas_environment_code
  customer     = var.root_id
  context2     = "01"
  context1     = "aut"

}

module "naming_rg_idt_monitoring" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//F02-naming-TAP?ref=main"


  tier         = 1
  region       = "aea"
  landing_zone = "idt"
  environment  = local.tas_environment_code
  customer     = var.root_id
  context2     = "01"
  context1     = "mon"

}

module "naming_rg_sec_keyvault" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//F02-naming-TAP?ref=main"


  tier         = 1
  region       = "aea"
  landing_zone = "sec"
  environment  = local.tas_environment_code
  customer     = var.root_id
  context2     = "01"
  context1     = "kv"

}

module "naming_rg_sec_defender" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//F02-naming-TAP?ref=main"


  tier         = 1
  region       = "aea"
  landing_zone = "sec"
  environment  = local.tas_environment_code
  customer     = var.root_id
  context2     = "01"
  context1     = "def"

}

module "naming_rg_sec_sentinel" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//F02-naming-TAP?ref=main"


  tier         = 1
  region       = "aea"
  landing_zone = "sec"
  environment  = local.tas_environment_code
  customer     = var.root_id
  context2     = "01"
  context1     = "sen"

}

module "naming_rg_sec_monitoring" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//F02-naming-TAP?ref=main"


  tier         = 1
  region       = "aea"
  landing_zone = "sec"
  environment  = local.tas_environment_code
  customer     = var.root_id
  context2     = "01"
  context1     = "mon"

}

module "naming_management_ase" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//F02-naming-TAP?ref=main"


  tier         = 1
  region       = "asa"
  landing_zone = "mgt"
  environment  = local.tas_environment_code
  customer     = var.root_id
  context2     = "01"
  context1     = "sentinel"

}

module "naming_management_monitor" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//F02-naming-TAP?ref=main"


  tier         = 1
  region       = "aea"
  landing_zone = "mgt"
  environment  = local.tas_environment_code
  customer     = var.root_id
  context2     = "01"
  context1     = "monitor"

}

module "naming_rg_law_sentinel" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//F02-naming-TAP?ref=main"


  tier         = 1
  region       = "aea"
  landing_zone = ""
  environment  = local.tas_environment_code
  customer     = var.root_id
  context2     = "01"
  context1     = "security"

}

module "naming_rg_mgt_tfstate" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//F02-naming-TAP?ref=main"


  tier         = 1
  region       = "aea"
  landing_zone = ""
  environment  = local.tas_environment_code
  customer     = var.root_id
  context2     = "01"
  context1     = "tfstate"

}

module "management_groups" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//F01-management-groups?ref=main"


  subscription_ids_by_mg         = var.subscription_ids_by_mg
  root_parent_id                 = var.root_parent_id
  root_name                      = var.root_name
  root_id                        = var.root_id
  deploy_sandbox_mg              = var.deploy_sandbox_mg
  deploy_prod_nonprod_separation = var.deploy_prod_nonprod_separation
  deploy_platform_mg             = var.deploy_platform_mg
  deploy_online_landing_zones    = var.deploy_online_landing_zones
  deploy_landing_zones_mg        = var.deploy_landing_zones_mg
  deploy_decommissioned_mg       = var.deploy_decommissioned_mg
  deploy_corp_landing_zones      = var.deploy_corp_landing_zones
  default_location               = var.default_location
  custom_platform_children       = var.custom_platform_children
  custom_landing_zone_children   = var.custom_landing_zone_children

}

module "naming_rt_gateway" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//F02-naming-TAP?ref=main"


  tier        = 1
  region      = "aea"
  environment = local.tas_environment_code
  customer    = var.root_id
  context2    = "azfwgateway"
  context1    = "t"

}

module "naming_fw_aue" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//F02-naming-TAP?ref=main"


  tier        = 1
  region      = "aea"
  environment = local.tas_environment_code
  customer    = var.root_id
  context2    = "01"

}

module "naming_fw_ause" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//F02-naming-TAP?ref=main"


  tier        = 1
  region      = "asa"
  environment = local.tas_environment_code
  customer    = var.root_id
  context2    = "01"

}

module "naming_fwpol_aue" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//F02-naming-TAP?ref=main"


  tier        = 1
  region      = "aea"
  environment = local.tas_environment_code
  customer    = var.root_id
  context2    = "01"
  context1    = "icy"

}

module "naming_fwpol_ause" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//F02-naming-TAP?ref=main"


  tier        = 1
  region      = "asa"
  environment = local.tas_environment_code
  customer    = var.root_id
  context2    = "02"
  context1    = "icy"

}

module "naming_fwpol_global" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//F02-naming-TAP?ref=main"


  tier        = 1
  region      = "gbl"
  environment = local.tas_environment_code
  customer    = var.root_id
  context2    = "01"
  context1    = "icy"

}

module "naming_law_sentinel" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//F02-naming-TAP?ref=main"


  tier        = 1
  region      = "aea"
  environment = local.tas_environment_code
  customer    = var.root_id
  context2    = ""
  context1    = "sentinel"

}

module "naming_law_monitor" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//F02-naming-TAP?ref=main"


  tier        = 1
  region      = "aea"
  environment = local.tas_environment_code
  customer    = var.root_id
  context2    = ""
  context1    = "monitor"

}

module "naming_dcr_security" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//F02-naming-TAP?ref=main"


  tier        = 1
  region      = "aea"
  environment = local.tas_environment_code
  customer    = var.root_id
  context2    = "01"
  context1    = "azure"

}

module "naming_bastion_nsg_aue" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//F02-naming-TAP?ref=main"


  tier         = 1
  region       = "aea"
  landing_zone = "cnt"
  environment  = local.tas_environment_code
  customer     = var.root_id
  count        = var.deploy_connectivity && var.deploy_bastion ? 1 : 0
  context2     = "01"
  context1     = "bstn"

}

module "firewall_baseline_rules" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//C15-firewall-baseline-rules?ref=main"


  source_addresses   = var.fw_platform_source_addresses
  network_rules      = var.firewall_baseline_network_rules
  firewall_policy_id = module.firewall_global_policy[0].id
  dnat_rules         = var.firewall_dnat_rules
  deploy_dnat_rules  = var.deploy_firewall_dnat_rules
  count              = var.deploy_connectivity ? 1 : 0
  application_rules  = var.firewall_baseline_application_rules

  depends_on = [
    module.alz_connectivity,
    time_sleep.wait_for_firewall,
  ]

  providers = {
    azurerm = azurerm.connectivity
  }

}

module "m07_data_collection_rules_security" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//M07-data-collection-rules?ref=main"


  tags                              = local.tags_security
  enable_associations               = var.enable_dcr_associations
  default_workspace_resource_id     = local.management_dcr_workspace_id
  default_resource_group_name       = local.security_dcr_resource_group_name
  default_location                  = local.security_dcr_location
  data_collection_rules             = try(local.security_dcr_configurations)
  data_collection_rule_associations = var.enable_dcr_associations ? {} : {}
  count                             = local.m07_can_deploy ? 1 : 0

  depends_on = [
    module.m01_log_analytics,
    module.s02-sentinel-v2,
  ]

  providers = {
    azurerm = azurerm.security
  }

}

module "m07_data_collection_rules" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//M07-data-collection-rules?ref=main"


  tags                              = local.tags_management
  enable_associations               = var.enable_dcr_associations
  default_workspace_resource_id     = local.management_dcr_workspace_id
  default_resource_group_name       = local.management_dcr_resource_group_name
  default_location                  = local.management_dcr_location
  data_collection_rules             = local.management_dcr_configurations
  data_collection_rule_associations = var.enable_dcr_associations ? {} : {}
  count                             = local.m07_can_deploy ? 1 : 0

  depends_on = [
    module.m01_log_analytics,
  ]

  providers = {
    azurerm = azurerm.management
  }

}

resource "azurerm_policy_definition" "firewall_diag_resource_specific" {
  policy_type = "Custom"
  policy_rule = jsonencode({
    if = {
      field  = "type"
      equals = "Microsoft.Network/azureFirewalls"
    }
    then = {
      effect = "DeployIfNotExists"
      details = {
        type = "Microsoft.Insights/diagnosticSettings"
        name = "[parameters('diagnosticSettingName')]"
        existenceCondition = {
          allOf = [
            {
              field  = "Microsoft.Insights/diagnosticSettings/workspaceId"
              equals = "[parameters('logAnalytics')]"
            },
            {
              field  = "Microsoft.Insights/diagnosticSettings/logAnalyticsDestinationType"
              equals = "Dedicated"
            }
          ]
        }
        roleDefinitionIds = [
          "/providers/Microsoft.Authorization/roleDefinitions/749f88d5-cbae-40b8-bcfc-e573ddc772fa",
          "/providers/Microsoft.Authorization/roleDefinitions/92aaf0da-9dab-42b6-94a3-d43ce8d16293"
        ]
        deployment = {
          properties = {
            mode = "incremental"
            template = {
              "$schema"      = "https://schema.management.azure.com/schemas/2019-04-01/deploymentTemplate.json#"
              contentVersion = "1.0.0.0"
              parameters = {
                resourceName          = { type = "string" }
                logAnalytics          = { type = "string" }
                location              = { type = "string" }
                diagnosticSettingName = { type = "string" }
              }
              resources = [
                {
                  type       = "Microsoft.Network/azureFirewalls/providers/diagnosticSettings"
                  apiVersion = "2021-05-01-preview"
                  name       = "[concat(parameters('resourceName'), '/Microsoft.Insights/', parameters('diagnosticSettingName'))]"
                  location   = "[parameters('location')]"
                  properties = {
                    workspaceId                 = "[parameters('logAnalytics')]"
                    logAnalyticsDestinationType = "Dedicated"
                    logs = [
                      {
                        categoryGroup = "allLogs"
                        enabled       = true
                      }
                    ]
                    metrics = [
                      {
                        category = "AllMetrics"
                        enabled  = true
                      }
                    ]
                  }
                }
              ]
            }
            parameters = {
              resourceName          = { value = "[field('name')]" }
              logAnalytics          = { value = "[parameters('logAnalytics')]" }
              location              = { value = "[field('location')]" }
              diagnosticSettingName = { value = "[parameters('diagnosticSettingName')]" }
            }
          }
        }
      }
    }
  })
  parameters = jsonencode({
    logAnalytics = {
      type = "String"
      metadata = {
        displayName = "Log Analytics Workspace"
        description = "Resource ID of the Sentinel LAW"
        strongType  = "omsWorkspace"
      }
    }
    diagnosticSettingName = {
      type = "String"
      metadata = {
        displayName = "Diagnostic Setting Name"
      }
      defaultValue = "setByPolicy-Sentinel"
    }
  })
  name = "deploy-fw-diag-dedicated"
  mode = "All"
  metadata = jsonencode({
    category = "Monitoring"
    version  = "1.0.0"
  })
  management_group_id = module.management_groups.root_mg_id
  display_name        = "Deploy Azure Firewall Diagnostic Settings to Log Analytics (Resource Specific)"
  description         = "DeployIfNotExists - sends allLogs from Firewall to Sentinel LAW in Resource Specific (Dedicated) mode."
}

resource "azurerm_management_group_policy_assignment" "firewall_diag_sentinel" {
  policy_definition_id = azurerm_policy_definition.firewall_diag_resource_specific.id
  parameters = jsonencode({
    logAnalytics = {
      value = module.m01_log_analytics[0].id
    }
  })
  name                = "fw-diag-sentinel"
  management_group_id = module.management_groups.root_mg_id
  location            = var.default_location
  enforce             = true
  display_name        = "Azure Firewall - Diag Settings to Sentinel (Resource Specific)"
  description         = "Sends allLogs from Firewall to Sentinel LAW in Resource Specific mode."

  depends_on = [
    module.management_groups,
    module.m01_log_analytics,
    azurerm_policy_definition.firewall_diag_resource_specific,
  ]

  identity {
    type = "SystemAssigned"
  }
}

resource "azurerm_role_assignment" "fw_diag_policy_la_contributor" {
  scope                = module.management_groups.root_mg_id
  role_definition_name = "Log Analytics Contributor"
  principal_id         = azurerm_management_group_policy_assignment.firewall_diag_sentinel.identity[0].principal_id
}

resource "azurerm_role_assignment" "fw_diag_policy_monitoring_contributor" {
  scope                = module.management_groups.root_mg_id
  role_definition_name = "Monitoring Contributor"
  principal_id         = azurerm_management_group_policy_assignment.firewall_diag_sentinel.identity[0].principal_id
}

resource "azurerm_resource_policy_exemption" "firewall_aue_diag_builtin" {
  resource_id          = try(module.alz_connectivity[0].firewall_resource_ids["australiaeast"])
  policy_assignment_id = azurerm_management_group_policy_assignment.deploy_diag_settings_law.id
  name                 = "exempt-fw-aue-diag-builtin"
  exemption_category   = "Mitigated"
  display_name         = "Firewall AUE: diag managed by custom Sentinel policy (Dedicated)"
  description          = "Firewall uses custom policy with Resource Specific mode instead of built-in initiative."
  count                = var.deploy_connectivity ? 1 : 0

  depends_on = [
    module.alz_connectivity,
  ]
}

resource "azurerm_resource_policy_exemption" "firewall_ause_diag_builtin" {
  resource_id          = try(module.alz_connectivity[0].firewall_resource_ids["australiasoutheast"])
  policy_assignment_id = azurerm_management_group_policy_assignment.deploy_diag_settings_law.id
  name                 = "exempt-fw-ause-diag-builtin"
  exemption_category   = "Mitigated"
  display_name         = "Firewall AUSE: diag managed by custom Sentinel policy (Dedicated)"
  description          = "Firewall uses custom policy with Resource Specific mode instead of built-in initiative."
  count                = var.deploy_connectivity && var.enable_secondary_region ? 1 : 0

  depends_on = [
    module.alz_connectivity,
  ]
}

resource "time_sleep" "wait_for_mg_subscription_placement" {
  depends_on = [
    module.l01-subscription-vending-v2,
  ]
  create_duration = "300s"
}

resource "azapi_update_resource" "defender_plan" {
  for_each = var.deploy_defender_for_cloud ? local.all_defender_pricing : {}

  depends_on = [
    module.management_groups,
    module.policy_assignments,
    time_sleep.wait_for_mg_subscription_placement,
  ]

  lifecycle {
    ignore_changes = [
      body,
    ]
  }
  type = "Microsoft.Security/pricings@2024-01-01"
  retry = {
    error_message_regex = ["Conflict"]
    interval_seconds    = 30
    max_retries         = 3
  }
  parent_id = "/subscriptions/${each.value.sub_id}"
  name      = each.value.resource_type
  body = {
    properties = merge(
      { pricingTier = "Standard" },
      each.value.subplan != null ? { subPlan = each.value.subplan } : {},
      length(each.value.extensions) > 0 ? { extensions = each.value.extensions } : {}
    )
  }
}

resource "azapi_resource" "brownfield_activity_logs" {
  for_each = var.enable_subscription_diagnostics && var.deploy_m01_log_analytics ? {
    for sub_key, sub in var.brownfield_spoke_subscription_ids :
    sub_key => sub.subscription_id
    if !sub.skip_activity_logs
  } : {}

  depends_on = [
    module.management_groups,
    module.m01_log_analytics,
    time_sleep.wait_for_mg_subscription_placement,
  ]
  type = "Microsoft.Insights/diagnosticSettings@2021-05-01-preview"
  retry = {
    error_message_regex = ["Conflict"]
    interval_seconds    = 30
    max_retries         = 3
  }
  parent_id = "/subscriptions/${each.value}"
  name      = "subscriptionLogsToLogAnalytics"
  body = {
    properties = {
      workspaceId = module.m01_log_analytics[0].id
      logs = [
        { category = "Administrative", enabled = true },
        { category = "Security", enabled = true },
        { category = "ServiceHealth", enabled = true },
        { category = "Alert", enabled = true },
        { category = "Recommendation", enabled = true },
        { category = "Policy", enabled = true },
        { category = "Autoscale", enabled = true },
        { category = "ResourceHealth", enabled = true },
      ]
    }
  }
}

resource "azurerm_management_group_policy_assignment" "deploy_diag_settings_law_monitor" {
  policy_definition_id = "/providers/Microsoft.Authorization/policySetDefinitions/0884adba-2312-4468-abeb-5422caed1038"
  parameters = jsonencode({
    logAnalytics = {
      value = module.m01_log_analytics_monitor[0].id
    }
    diagnosticSettingName = {
      value = "setByPolicy-LogAnalytics-Monitor"
    }
    resourceTypeList = {
      value = var.monitor_diagnostic_resource_types
    }
  })
  name                = "deploy-diag-law-monitor"
  management_group_id = module.management_groups.root_mg_id
  location            = var.default_location
  enforce             = true
  display_name        = "Deploy Diagnostic Settings (allLogs) to Log Analytics – Monitoring"
  description         = "Auto-deploy diagnostic settings using allLogs category group to Monitoring Log Analytics workspace for operational resources."
  count               = var.deploy_m01_log_analytics_monitor ? 1 : 0

  depends_on = [
    module.management_groups,
    module.m01_log_analytics_monitor,
  ]

  identity {
    type = "SystemAssigned"
  }
}

resource "azurerm_role_assignment" "diag_policy_monitor_log_analytics_contributor" {
  scope                = module.management_groups.root_mg_id
  role_definition_name = "Log Analytics Contributor"
  principal_id         = try(azurerm_management_group_policy_assignment.deploy_diag_settings_law_monitor[0].identity[0].principal_id)
  count                = var.deploy_m01_log_analytics_monitor ? 1 : 0
}

resource "azurerm_role_assignment" "diag_policy_monitor_monitoring_contributor" {
  scope                = module.management_groups.root_mg_id
  role_definition_name = "Monitoring Contributor"
  principal_id         = try(azurerm_management_group_policy_assignment.deploy_diag_settings_law_monitor[0].identity[0].principal_id)
  count                = var.deploy_m01_log_analytics_monitor ? 1 : 0
}

module "s02-sentinel-v2" {
  source = "git::https://github.com/Experteq-MSP/terraform-modules//S02-sentinel-v2?ref=main"


  watchlists                   = var.sentinel_watchlists
  ueba_data_sources            = var.sentinel_ueba_data_sources
  tags                         = local.tags_management
  resource_group_name          = module.m01_log_analytics[0].resource_group_name
  log_analytics_workspace_name = module.m01_log_analytics[0].name
  log_analytics_workspace_id   = module.m01_log_analytics[0].id
  enable_ueba                  = var.sentinel_enable_ueba
  defender_for_cloud_subscriptions = merge(
    {
      for k, v in {
        security     = var.existing_subscriptions["security"].subscription_id
        management   = var.existing_subscriptions["management"].subscription_id
        identity     = var.existing_subscriptions["identity"].subscription_id
        connectivity = var.existing_subscriptions["connectivity"].subscription_id
      } : k => v
      if !contains([for b in values(var.brownfield_spoke_subscription_ids) : b.subscription_id], v)
    },
    var.deploy_spokes ? {
      for key, sub_id in var.spoke_subscription_ids :
      "client-${key}" => sub_id
    } : {},
    {
      for key, sub in var.brownfield_spoke_subscription_ids :
      "brownfield-${key}" => sub.subscription_id
    }
  )
  data_connectors = var.sentinel_data_connectors
  cloudflare_ccf = var.sentinel_data_connectors.cloudflare ? {
    storage_account_name  = var.cloudflare_storage_account_name
    location              = var.default_location
    sentinel_sp_object_id = var.cloudflare_sentinel_sp_object_id
    storage_allowed_ips   = var.cloudflare_logpush_allowed_ips

    install_content_hub_solution = var.cloudflare_install_content_hub_solution
  } : null

  count = local.s02_can_deploy ? 1 : 0

  depends_on = [
    module.m01_log_analytics,
    module.l01-subscription-vending-v2,
    time_sleep.wait_for_security_rg,
  ]

  providers = {
    azurerm = azurerm.security
    azapi   = azapi.security
  }

}

