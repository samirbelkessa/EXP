# All variables as it would be defined in the .tfvars file.

brainboard_spn_object_id = "197c2b27-e2df-4b24-956d-dc411e037fe3"
brownfield_spoke_subscription_ids = {
  udanonprod = {
    subscription_id    = "f8ec6547-e216-4dbf-b6d6-1df6dec0e4a1"
    archetype          = "corp_nonprod"
    skip_activity_logs = false
    skip_defender      = false
  }
  udaprod = {
    subscription_id    = "a231d574-eff6-4b65-a25e-c093eaac17eb"
    archetype          = "corp_prod"
    skip_activity_logs = false
    skip_defender      = false
  }
  connectivity = {
    subscription_id    = "87de37d9-f9e1-4a7b-b524-6f6c5f541e9c"
    archetype          = "corp_prod"
    skip_activity_logs = true
    skip_defender      = true
  }
}
connectivity_cost_center         = "NIC"
connectivity_environment         = "Production"
customer_name                    = "3fca4456-e3bc-4573-ac4f-68f4045f765a"
deploy_asr_alerts                = false
deploy_bastion                   = false
deploy_connectivity              = false
deploy_hub_vnet_flow_log         = true
deploy_m01_log_analytics_monitor = true
deploy_s02_sentinel              = true
deploy_sentinel_powerbi          = false
deploy_spoke_vnet_flow_logs      = true
deploy_spokes                    = false
diagnostics_storage_network_rules = {
  default_action             = "Deny"
  bypass                     = ["AzureServices", "Logging", "Metrics"]
  ip_rules                   = []
  virtual_network_subnet_ids = []
}
enable_dns_resolver                   = false
enable_lighthouse                     = true
enable_remediation                    = true
enable_resource_provider_registration = true
enable_subscription_diagnostics       = true
enable_vpn_gateway                    = true
environment                           = "prod"
existing_subscriptions = {
  connectivity = {
    archetype       = "connectivity"
    subscription_id = "87de37d9-f9e1-4a7b-b524-6f6c5f541e9c"
  }
  identity = {
    archetype       = "identity"
    subscription_id = "4c4cf8e0-048e-4ce6-bd7c-3264d7f98b0b"
  }
  management = {
    archetype       = "management"
    subscription_id = "e537f91e-fd43-44e5-9cc2-391594f5cf36"
  }
  security = {
    archetype       = "management"
    subscription_id = "66d438e7-a32a-466b-980c-5213602858d2"
  }
}
firewall_idps_mode         = "Deny"
firewall_sku_tier          = "Standard"
firewall_threat_intel_mode = "Deny"
fw_platform_source_addresses = [
  "10.247.248.0/22",
  "10.247.252.0/22",
]
global_tags = {
  Environment        = "prod"
  Owner              = "devsecops@experteq.com"
  CostCenter         = "IT-PLATFORM-001"
  Application        = "Landing Zone"
  Project            = "Azure-Landing-Zone"
  Criticality        = "Critical"
  DataClassification = "Internal"
  Department         = "IT Infrastructure"
  ManagedBy          = "Terraform"
  Company            = "ASDistribution"
}
hub_gateway_routes = {
  FromGatewayToexpnaea2subcmdp01       = { address_prefix = "10.247.251.128/27" }
  FromGatewayToexpnaea2subcmdppep01    = { address_prefix = "10.247.251.160/27" }
  FromGatewayToexpnaea2subcmdpjmp01    = { address_prefix = "10.247.251.192/28" }
  FromGatewayToexpnaea2subcmdpvdgtwy01 = { address_prefix = "10.247.251.224/27" }
}
hub_subnets_aue = {
  gateway_subnet                = "10.247.248.0/26"
  bastion_subnet                = "10.247.248.64/26"
  firewall_subnet               = "10.247.248.128/26"
  appgateway_subnet             = "10.247.248.192/27"
  firewall_management_subnet    = "10.247.248.224/27"
  route_server_subnet           = "10.247.249.0/27"
  private_link_endpoints_subnet = "10.247.249.32/26"
  dns_resolver_inbound_subnet   = "10.247.249.96/27"
  dns_resolver_outbound_subnet  = "10.247.249.128/27"
  platform_management_subnet    = "10.247.249.160/27"
  appgateway_expansion_subnet   = "10.247.249.192/26"
}
hub_vnet_address_space_aue  = ["10.247.248.0/23"]
hub_vnet_address_space_ause = ["10.247.252.0/23"]
lighthouse_authorizations = [
  {
    principal_id           = "422f0e03-3bbb-47ac-8873-1a8f5c3445f2"
    role_definition_id     = "acdd72a7-3385-48ef-bd42-f606fba81ae7"
    principal_display_name = "re_csp_exp_mgd_cld_reader_aad"
  },
  {
    principal_id           = "b75f5ed3-e175-4014-bfd6-019eeb80e62f"
    role_definition_id     = "73c42c96-874c-492b-b04d-ab87d138a893"
    principal_display_name = "re_csp_exp_mgd_cld_lawreader_aad"
  },
  {
    principal_id           = "27a43f53-1b62-4489-afe3-3d037e1215f2"
    role_definition_id     = "fa23ad8b-c56e-40d8-ac0c-ce449e1d2c64"
    principal_display_name = "re_csp_exp_mgd_cld_billingreader_aad"
  },
  {
    principal_id           = "a2d10230-eaea-4c4f-89ca-eece550e7f2c"
    role_definition_id     = "3e150937-b8fe-4cfb-8069-0eaf05ecd056"
    principal_display_name = "re_csp_exp_mgd_cld_sentinelresponder_aad"
  }
]
lighthouse_eligible_authorizations = [
  {
    principal_id           = "dbe57856-d2f2-4376-83e9-8b652c4a8c09"
    role_definition_id     = "b24988ac-6180-42a0-ab88-20f7382dd24c"
    principal_display_name = "re_csp_exp_mgd_cld_contributor_aad"
  },
  {
    principal_id           = "bd1a4c6f-88cf-4d25-ada3-433fb1264a98"
    role_definition_id     = "9980e02c-c2be-4d73-94e8-173b1dc7cf3c"
    principal_display_name = "re_csp_exp_mgd_cld_vmcontributor_aad"
  },
  {
    principal_id           = "9a16d86c-c461-464c-869a-707b4e515988"
    role_definition_id     = "de139f84-1756-47ae-9be6-808fbbe84772"
    principal_display_name = "re_csp_exp_mgd_cld_webcontributor_aad"
  },
  {
    principal_id           = "dd0b8f34-938d-4f8c-b0d5-259220cc2bb1"
    role_definition_id     = "4d97b98b-1d4f-4787-a291-c67834d212e7"
    principal_display_name = "re_csp_exp_mgd_cld_networkcontributor_aad"
  },
  {
    principal_id           = "a369d2e0-15b5-4992-a48f-87857bc64e96"
    role_definition_id     = "17d1049b-9a84-46fb-8f53-869881c3d3ab"
    principal_display_name = "re_csp_exp_mgd_cld_storagecontributor_aad"
  },
  {
    principal_id           = "d1d89d0b-b526-4601-bf2a-33bfd139ffa9"
    role_definition_id     = "fb1c8493-542b-48eb-b624-b4c8fea62acd"
    principal_display_name = "re_csp_exp_mgd_cld_policycontributor_aad"
  },
  {
    principal_id           = "d1504eda-53b6-41ec-901f-e62fdc5375ab"
    role_definition_id     = "39bc4728-0917-49c7-9d2c-d95423bc2eb4"
    principal_display_name = "re_csp_exp_mgd_cld_securityreader_aad"
  }
]
log_analytics_retention_days = 90
log_retention_days           = 90
management_group_id          = "3fca4456-e3bc-4573-ac4f-68f4045f765a"
resource_health_alert_config = {
  enabled         = true
  name            = "AS Distribution - Resource Health"
  description     = "Alerts when Azure resources become degraded or unavailable"
  current_states  = ["Degraded", "Unavailable"]
  previous_states = ["Available"]
  reason_types    = ["PlatformInitiated", "Unknown", "UserInitiated"]
  severity        = "warning"
}
root_id        = "nic"
root_name      = "nic"
root_parent_id = "3fca4456-e3bc-4573-ac4f-68f4045f765a"
sentinel_data_connectors = {
  azure_active_directory           = false
  azure_activity                   = true
  defender_for_cloud               = true
  threat_intelligence              = false
  microsoft_cloud_app_security     = false
  office_365                       = false
  microsoft_365_defender           = false
  azure_advanced_threat_protection = false
  microsoft_business_applications  = false
  # Via azapi_resource in orchestrator
  entra_id_protection = false
  # Via AMA Data Collection Rules (configured in DCR section)
  windows_security_events = true
  syslog_via_ama          = true
  windows_server_dns      = false
  # Via diagnostic settings on SQL resources
  azure_sql_database = true
  # Via NSG Flow Logs
  network_security_groups = true
  # Via Logic App deployment (Content Hub)
  misp2sentinel   = false
  azure_key_vault = true
  power_bi        = true
  # Via Cloudflare CCF using Azure Blob Container
  cloudflare = true

}
sentinel_watchlists = {}
service_health_alert_config = {
  enabled     = true
  name        = "AS Distribution - Service Health"
  description = "Alerts for Azure service health incidents affecting Australia regions"
  event_types = ["Incident", "Maintenance", "Security", "Informational"]
  regions     = ["Australia East", "Australia Southeast", "Global"]
  services    = []
  severity    = "critical"
}
spoke_subscription_ids = {
  dev = "451e4258-070d-4f43-b087-a5d933c439c2"
}
spokes = {
  dev = {
    environment             = "Development"
    instance                = "01"
    address_space           = ["172.18.132.0/24"]
    custom_nsg_names        = { jmp = "isvnaea1subcclnjmp01" }
    allow_gateway_transit   = true
    use_remote_gateways     = true
    enable_vnet_diagnostics = false
    enable_nsg_diagnostics  = false
    subnets = {
      aks = { address_prefixes = ["172.18.132.0/27"] }
      jmp = { address_prefixes = ["172.18.132.32/27"] }
      pep = { address_prefixes = ["172.18.132.64/26"], private_endpoint_network_policies = "Disabled" }
      pls = { address_prefixes = ["172.18.132.128/25"], private_link_service_network_policies_enabled = false }
    }
    additional_vnets = {
      cin = {
        address_space               = ["172.18.136.0/22"]
        allow_gateway_transit       = true
        hub_allow_forwarded_traffic = true
        use_remote_gateways         = true
        subnets = {
          pep = {
            address_prefixes                  = ["172.18.136.0/22"]
            private_endpoint_network_policies = "Disabled"
          }
        }
      }
    }
    nsg_rules = {
      # --- AKS subnet ---
      "AKS_Internet_OutBound" = {
        nsg_key                    = "aks"
        priority                   = 2000
        direction                  = "Outbound"
        access                     = "Allow"
        protocol                   = "*"
        source_port_range          = "*"
        source_address_prefix      = "172.18.132.0/27"
        destination_address_prefix = "Internet"
        destination_port_range     = "*"
      }
      "Allow-Intra-Subnet_Inbound" = {
        nsg_key                    = "aks"
        priority                   = 2000
        direction                  = "Inbound"
        access                     = "Allow"
        protocol                   = "*"
        source_port_range          = "*"
        source_address_prefix      = "172.18.132.0/27"
        destination_address_prefix = "172.18.132.0/27"
        destination_port_range     = "*"
      }
      "Allow-Intra-Subnet_Outbound" = {
        nsg_key                    = "aks"
        priority                   = 2001
        direction                  = "Outbound"
        access                     = "Allow"
        protocol                   = "*"
        source_port_range          = "*"
        source_address_prefix      = "172.18.132.0/27"
        destination_address_prefix = "172.18.132.0/27"
        destination_port_range     = "*"
      }
      "AllowAksToPEPSub_Outbound" = {
        nsg_key                    = "aks"
        priority                   = 2002
        direction                  = "Outbound"
        access                     = "Allow"
        protocol                   = "*"
        source_port_range          = "*"
        source_address_prefix      = "172.18.132.0/27"
        destination_address_prefix = "172.18.132.64/26"
        destination_port_range     = "*"
      }
      "AllowAksToCINPEPSub_Outbound" = {
        nsg_key                    = "aks"
        priority                   = 2003
        direction                  = "Outbound"
        access                     = "Allow"
        protocol                   = "*"
        source_port_range          = "*"
        source_address_prefix      = "172.18.132.0/27"
        destination_address_prefix = "172.18.136.0/22"
        destination_port_range     = "*"
      }
      # --- PEP subnet ---
      "Allow_Outbound_to_AzureCloud_PEP" = {
        nsg_key                    = "pep"
        priority                   = 990
        direction                  = "Outbound"
        access                     = "Allow"
        protocol                   = "Tcp"
        source_port_range          = "*"
        source_address_prefix      = "VirtualNetwork"
        destination_address_prefix = "Internet"
        destination_port_ranges    = ["443", "80", "1688"]
      }
      "AllowAksToPEPSub_Inbound" = {
        nsg_key                    = "pep"
        priority                   = 2000
        direction                  = "Inbound"
        access                     = "Allow"
        protocol                   = "*"
        source_port_range          = "*"
        source_address_prefix      = "172.18.132.0/27"
        destination_address_prefix = "172.18.132.64/26"
        destination_port_range     = "*"
      }
      "AllowPEPSubToVNet_Outbound" = {
        nsg_key                    = "pep"
        priority                   = 2000
        direction                  = "Outbound"
        access                     = "Allow"
        protocol                   = "*"
        source_port_range          = "*"
        source_address_prefix      = "172.18.132.64/26"
        destination_address_prefix = "VirtualNetwork"
        destination_port_range     = "*"
      }
      # --- Jump subnet ---
      "Allow_Outbound_to_AzureCloud_Jump" = {
        nsg_key                    = "jmp"
        priority                   = 990
        direction                  = "Outbound"
        access                     = "Allow"
        protocol                   = "Tcp"
        source_port_range          = "*"
        source_address_prefix      = "VirtualNetwork"
        destination_address_prefix = "Internet"
        destination_port_ranges    = ["443", "80", "1688"]
      }
      "Jump_Internet_OutBound" = {
        nsg_key                    = "jmp"
        priority                   = 2000
        direction                  = "Outbound"
        access                     = "Allow"
        protocol                   = "*"
        source_port_range          = "*"
        source_address_prefix      = "172.18.132.32/27"
        destination_address_prefix = "Internet"
        destination_port_range     = "*"
      }
      "AllowJumpSubToVNet_Outbound" = {
        nsg_key                    = "jmp"
        priority                   = 2001
        direction                  = "Outbound"
        access                     = "Allow"
        protocol                   = "*"
        source_port_range          = "*"
        source_address_prefix      = "172.18.132.32/27"
        destination_address_prefix = "VirtualNetwork"
        destination_port_range     = "*"
      }
    }
  }
}
tags = {
  archuuid = "bd906f28-ddda-4429-a25e-58b6dbf2e0db"
  env      = "Development"
}
vpn_ngbl1_shared_key = "Cj3P2MFto9NCWeAquUSsZjquIaP52Z88ljf"
