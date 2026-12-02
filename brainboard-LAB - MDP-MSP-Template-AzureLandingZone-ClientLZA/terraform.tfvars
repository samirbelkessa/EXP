# All variables as it would be defined in the .tfvars file.

brownfield_spoke_subscription_ids = {
  analytics = {
    subscription_id    = "c5204eba-5fb5-405c-9d3e-6da141383a35"
    archetype          = "corp_nonprod"
    skip_activity_logs = true
    skip_defender      = true
  }
  data = {
    subscription_id    = "451e4258-070d-4f43-b087-a5d933c439c2"
    archetype          = "corp_nonprod"
    skip_activity_logs = true
    skip_defender      = true
  }
  CluedIn = {
    subscription_id    = "10f511e7-59c2-4db5-9237-bdd267ee328f"
    archetype          = "corp_nonprod"
    skip_activity_logs = true
    skip_defender      = true
  }
  experteq = {
    subscription_id    = "daf63059-194f-45a3-8073-ee64c840ba4b"
    archetype          = "corp_nonprod"
    skip_activity_logs = true
    skip_defender      = true
  }
}
cloudflare_logpush_allowed_ips = [
  # ── Cloudflare public IPv4 ranges (www.cloudflare.com/ips) ──
  "173.245.48.0/20",
  "103.21.244.0/22",
  "103.22.200.0/22",
  "103.31.4.0/22",
  "141.101.64.0/18",
  "108.162.192.0/18",
  "190.93.240.0/20",
  "188.114.96.0/20",
  "197.234.240.0/22",
  "198.41.128.0/17",
  "162.158.0.0/15",
  "104.16.0.0/13",
  "104.24.0.0/14",
  "172.64.0.0/13",
  "131.0.72.0/22",
  # ── Scuba service tag (Sentinel CCF poller) ──
  "4.150.34.96/29",
  "4.150.232.16/29",
  "4.190.132.16/29",
  "4.194.228.0/29",
  "4.199.173.4/30",
  "4.229.112.100/30",
  "4.243.117.44/30",
  "9.160.56.72/29",
  "9.160.60.84/30",
  "9.205.48.72/29",
  "9.234.62.160/30",
  "9.234.71.84/30",
  "20.6.139.232/29",
  "20.15.135.0/29",
  "20.17.127.192/29",
  "20.18.4.152/29",
  "20.19.31.176/29",
  "20.26.21.232/29",
  "20.42.174.32/28",
  "20.111.111.28/30",
  "20.164.154.32/29",
  "20.167.128.240/29",
  "20.175.6.248/29",
  "20.200.166.216/29",
  "20.203.91.88/29",
  "20.204.198.192/29",
  "20.207.174.80/29",
  "20.211.228.96/29",
  "20.213.198.72/29",
  "20.213.226.184/29",
  "20.214.133.88/29",
  "20.220.5.160/29",
  "20.226.208.184/29",
  "20.233.129.152/29",
  "20.241.116.184/29",
  "40.80.103.224/29",
  "40.117.27.192/29",
  "48.195.218.212/30",
  "48.195.239.128/27",
  "48.196.101.64/29",
  "48.197.92.176/29",
  "48.198.102.192/29",
  "48.199.8.0/30",
  "48.199.12.192/28",
  "48.200.91.184/29",
  "48.216.34.128/29",
  "48.219.208.72/29",
  "48.219.213.176/30",
  "48.221.145.84/30",
  "51.4.136.72/29",
  "51.4.143.88/30",
  "51.56.83.112/30",
  "51.142.131.240/29",
  "52.148.43.192/29",
  "52.172.85.24/29",
  "52.188.246.16/28",
  "57.151.222.216/29",
  "57.158.117.232/30",
  "68.154.144.172/30",
  "68.210.175.8/29",
  "68.210.183.124/30",
  "68.211.15.160/29",
  "68.219.174.64/28",
  "68.219.193.80/28",
  "70.153.166.216/29",
  "72.155.53.168/30",
  "74.7.56.200/29",
  "74.7.60.200/30",
  "74.7.193.48/29",
  "74.162.131.40/30",
  "74.163.219.216/30",
  "74.242.4.80/29",
  "74.249.142.200/29",
  "85.211.79.128/29",
  "104.208.170.56/29",
  "104.208.180.140/30",
  "134.138.83.8/29",
  "135.13.132.204/30",
  "135.149.122.216/30",
  "135.149.132.56/30",
  "135.171.137.92/30",
  "135.171.138.48/28",
  "145.191.2.72/30",
  "168.61.240.128/29",
  "172.165.73.64/29",
  "172.165.73.72/30",
  "172.172.252.120/29",
  "172.172.255.128/29",
  "172.175.125.64/29",
  "172.186.55.236/30",
  "172.187.71.68/30",
  "172.191.219.40/29",
  "172.194.82.248/29",
  "172.198.98.184/29",
  "172.204.167.112/29",
  "172.204.242.56/30",
  "172.209.80.176/30",
  "172.209.193.0/30",
]
cloudflare_install_content_hub_solution = true
cloudflare_sentinel_sp_object_id = "e2475ca3-96a5-4010-a188-25d2f8b65c7c"
cloudflare_storage_account_name  = "aaapaea1stacfcn01"
connectivity_cost_center         = "aaa"
connectivity_environment         = "NonProduction"
deploy_asr_alerts                = false
deploy_bastion                   = false
deploy_connectivity              = true
deploy_hub_vnet_flow_log         = true
deploy_m01_log_analytics_monitor = true
deploy_resource_lock             = false
deploy_s02_sentinel              = true
deploy_sentinel_powerbi          = false
deploy_spoke_vnet_flow_logs      = true
deploy_spokes                    = true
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
environment                           = "dev"
existing_subscriptions = {
  connectivity = {
    archetype       = "connectivity"
    subscription_id = "7290fa66-e535-4f8c-bd05-cc4513a39b20"
  }
  identity = {
    archetype       = "identity"
    subscription_id = "b8e6686b-c898-48a0-baa4-928f208415c7"
  }
  management = {
    archetype       = "management"
    subscription_id = "bd418b4f-7688-4740-bc2c-1587fa91579a"
  }
  security = {
    archetype       = "management"
    subscription_id = "9ec23f5b-60ab-4052-a62e-3c35b71b6c34"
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
  Environment        = "nonprod"
  Owner              = "devsecops@experteq.com"
  CostCenter         = "IT-PLATFORM-001"
  Application        = "Landing Zone"
  Project            = "Azure-Landing-Zone"
  Criticality        = "Critical"
  DataClassification = "Internal"
  Department         = "IT Infrastructure"
  ManagedBy          = "Terraform"
  Company            = "AAACompany"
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
resource_health_alert_config = {
  enabled         = true
  name            = "AAA Company - Resource Health"
  description     = "Alerts when Azure resources become degraded or unavailable"
  current_states  = ["Degraded", "Unavailable"]
  previous_states = ["Available"]
  reason_types    = ["PlatformInitiated", "Unknown", "UserInitiated"]
  severity        = "warning"
}
root_id        = "aaa"
root_name      = "aaa"
root_parent_id = "f99285bf-47be-4ab5-960b-9d39f69284ee"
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
  misp2sentinel   = true
  azure_key_vault = true
  power_bi        = true
  cloudflare      = false

}
sentinel_watchlists = {}
service_health_alert_config = {
  enabled     = true
  name        = "AAA Company - Service Health"
  description = "Alerts for Azure service health incidents affecting Australia regions"
  event_types = ["Incident", "Maintenance", "Security", "Informational"]
  regions     = ["Australia East", "Australia Southeast", "Global"]
  services    = []
  severity    = "critical"
}
spoke_subscription_ids = {
  dev = "ab30100c-82dd-4b90-9058-dcc105c2d513"
}

spokes = {
  dev = {
    environment             = "Development"
    instance                = "01"
    address_space           = ["172.18.132.0/24"]
    custom_nsg_names        = { jmp = "aaanaea1subcclnjmp01" }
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
