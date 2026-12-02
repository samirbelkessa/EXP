variable "Brainboard_IP_Range_List" {
  type    = list(string)
  default = ["3.18.12.57", "3.19.117.9", "3.12.21.31", "3.140.65.244", "18.223.219.168", "3.139.254.14", "3.109.176.247", "13.235.196.228", "3.108.102.235", "35.154.77.165", "159.196.14.175/32"]
}

variable "action_groups_custom_name" {
  description = "Custom name prefix for action groups."
  type        = string
  default     = null
}

variable "activity_log_admin_alert_config" {
  description = "Activity Log administrative alert configuration."
  type = object({
    enabled         = bool
    name            = string
    description     = string
    operation_names = list(string)
    status          = list(string)
    severity        = string
  })
  default = {
    enabled     = true
    name        = "ISV Critical Deletions Alert"
    description = "Alerts on critical resource deletions"
    operation_names = [
      "Microsoft.Resources/subscriptions/resourceGroups/delete",
      "Microsoft.Compute/virtualMachines/delete",
      "Microsoft.Sql/servers/delete",
      "Microsoft.Storage/storageAccounts/delete",
      "Microsoft.KeyVault/vaults/delete",
      "Microsoft.Network/virtualNetworks/delete"
    ]
    status   = ["Succeeded"]
    severity = "critical"
  }
}

variable "activity_log_law_id" {
  description = "Resource ID of the EXP-managed LAW for subscription activity logs."
  type        = string
  default     = ""

  validation {
    condition     = var.activity_log_law_id == "" || can(regex("^/subscriptions/[0-9a-f-]+/resourceGroups/.+/providers/Microsoft.OperationalInsights/workspaces/.+$", var.activity_log_law_id))
    error_message = "variable value does not match the validator"
  }
}

variable "activity_log_security_alert_config" {
  description = "Activity Log security alert configuration."
  type = object({
    enabled         = bool
    name            = string
    description     = string
    operation_names = list(string)
    status          = list(string)
    severity        = string
  })
  default = {
    enabled         = false
    name            = "Security Alert"
    description     = "Security related alerts"
    operation_names = []
    status          = ["Succeeded"]
    severity        = "critical"
  }
}

variable "alerts_custom_name_prefix" {
  description = "Custom name prefix for alerts."
  type        = string
  default     = null
}

variable "allowed_regions" {
  description = "List of allowed Azure regions for policy enforcement."
  type        = list(string)
  default     = ["australiaeast"]
}

variable "allowed_vm_skus_sandbox" {
  type    = list(string)
  default = ["Standard_B1s", "Standard_B1ms", "Standard_B2s", "Standard_B2ms", "Standard_D2s_v3", "Standard_D2s_v4", "Standard_D2s_v5"]
}

variable "application" {
  description = "Application name for F03 tags."
  type        = string
  default     = "Platform Management"
}

variable "application_gateway_autoscale" {
  description = "Autoscale configuration for Application Gateway"
  type = object({
    min_capacity = number
    max_capacity = number
  })
  default = {
    min_capacity = 1
    max_capacity = 10
  }
}

variable "application_gateway_backend_http_settings" {
  description = "Backend HTTP settings configuration"
  type = map(object({
    name                                = string
    port                                = number
    protocol                            = string
    cookie_based_affinity               = optional(string, "Disabled")
    request_timeout                     = optional(number, 30)
    probe_name                          = optional(string)
    pick_host_name_from_backend_address = optional(bool, false)
    host_name                           = optional(string)
    path                                = optional(string)
    trusted_root_certificate_names      = optional(list(string))
  }))
  default = {
    default = {
      cookie_based_affinity               = "Disabled"
      host_name                           = null
      name                                = "default-http-settings"
      path                                = null
      pick_host_name_from_backend_address = false
      port                                = 80
      probe_name                          = null
      protocol                            = "Http"
      request_timeout                     = 30
      trusted_root_certificate_names      = null
    }
  }
}

variable "application_gateway_backend_pools" {
  description = "Backend address pools configuration"
  type = map(object({
    name         = string
    fqdns        = optional(set(string))
    ip_addresses = optional(set(string))
  }))
  default = {
    default = {
      fqdns        = null
      ip_addresses = null
      name         = "default-backend-pool"
    }
  }
}

variable "application_gateway_enable_private_frontend" {
  description = "Enable private frontend IP configuration"
  type        = bool
  default     = false
}

variable "application_gateway_frontend_ports" {
  description = "Frontend ports configuration"
  type = map(object({
    name = string
    port = number
  }))
  default = {
    http = {
      name = "port-80"
      port = 80
    }
    https = {
      name = "port-443"
      port = 443
    }
  }
}

variable "application_gateway_health_probes" {
  description = "Health probe configurations"
  type = map(object({
    name                                      = string
    protocol                                  = string
    path                                      = string
    interval                                  = number
    timeout                                   = number
    unhealthy_threshold                       = number
    host                                      = optional(string, "127.0.0.1")
    port                                      = optional(number)
    pick_host_name_from_backend_http_settings = optional(bool, false)
    minimum_servers                           = optional(number, 0)
    match = optional(object({
      body        = optional(string)
      status_code = list(string)
    }))
  }))
  default = {}
}

variable "application_gateway_http_listeners" {
  description = "HTTP listeners configuration"
  type = map(object({
    name                           = string
    frontend_port_name             = string
    frontend_ip_configuration_name = optional(string)
    host_name                      = optional(string)
    host_names                     = optional(list(string))
    ssl_certificate_name           = optional(string)
    require_sni                    = optional(bool, false)
    firewall_policy_id             = optional(string)
  }))
  default = {
    default = {
      firewall_policy_id             = null
      frontend_ip_configuration_name = null
      frontend_port_name             = "port-80"
      host_name                      = null
      host_names                     = null
      name                           = "default-http-listener"
      require_sni                    = false
      ssl_certificate_name           = null
    }
  }
}

variable "application_gateway_name" {
  description = "Name of the Application Gateway"
  type        = string
  default     = "agw-hub-aue-001"
}

variable "application_gateway_private_ip_address" {
  description = "Private IP address for Application Gateway (optional)"
  type        = string
  default     = null
}

variable "application_gateway_request_routing_rules" {
  description = "Request routing rules configuration"
  type = map(object({
    name                        = string
    rule_type                   = string
    http_listener_name          = string
    backend_address_pool_name   = string
    backend_http_settings_name  = string
    priority                    = number
    url_path_map_name           = optional(string)
    redirect_configuration_name = optional(string)
    rewrite_rule_set_name       = optional(string)
  }))
  default = {
    default = {
      backend_address_pool_name   = "default-backend-pool"
      backend_http_settings_name  = "default-http-settings"
      http_listener_name          = "default-http-listener"
      name                        = "default-routing-rule"
      priority                    = 100
      redirect_configuration_name = null
      rewrite_rule_set_name       = null
      rule_type                   = "Basic"
      url_path_map_name           = null
    }
  }
}

variable "application_gateway_sku" {
  description = "SKU configuration for Application Gateway"
  type = object({
    name     = string
    tier     = string
    capacity = optional(number, null)
  })
  default = {
    name     = "WAF_v2"
    tier     = "WAF_v2"
    capacity = null
  }

  validation {
    condition     = contains(["Standard_v2", "WAF_v2"], var.application_gateway_sku.name)
    error_message = "variable value does not match the validator"
  }
}

variable "application_gateway_ssl_certificates" {
  description = "SSL certificates configuration (Key Vault integration)"
  type = map(object({
    name                = string
    key_vault_secret_id = optional(string)
    data                = optional(string)
    password            = optional(string)
  }))
  default   = {}
  sensitive = true
}

variable "application_gateway_ssl_policy" {
  description = "SSL policy configuration"
  type = object({
    policy_type          = string
    min_protocol_version = string
    cipher_suites        = optional(list(string))
  })
  default = {
    policy_type          = "Predefined"
    min_protocol_version = "TLSv1_2"
    cipher_suites        = null
  }
}

variable "application_gateway_subnet_address_prefix" {
  description = "Address prefix for Application Gateway subnet (minimum /26)"
  type        = string
  default     = "172.18.128.192/27"
}

variable "application_gateway_zones" {
  description = "Availability zones for Application Gateway"
  type        = set(string)
  default     = ["1", "2", "3"]
}

variable "archetypes_to_deploy" {
  type    = list(string)
  default = ["online-prod", "online-nonprod", "corp-prod", "corp-nonprod", "sandbox", "decommissioned"]
}

variable "automation_custom_name" {
  description = "Custom name for Automation Account."
  type        = string
  default     = null
}

variable "automation_public_access" {
  description = "Enable public network access for Automation Account."
  type        = bool
  default     = true
}

variable "base_nsg_rules" {
  description = "Base NSG rules applied to all spoke environments. Keyed by rule name."
  type = map(object({
    priority                     = number
    direction                    = string
    access                       = string
    protocol                     = string
    source_port_range            = optional(string, "*")
    source_port_ranges           = optional(list(string), null)
    destination_port_range       = optional(string, null)
    destination_port_ranges      = optional(list(string), null)
    source_address_prefix        = optional(string, null)
    source_address_prefixes      = optional(list(string), null)
    destination_address_prefix   = optional(string, null)
    destination_address_prefixes = optional(list(string), null)
  }))
  default = {
    Azure_ActiveDirectory_OutBound = {
      access                       = "Allow"
      destination_address_prefix   = "AzureActiveDirectory"
      destination_address_prefixes = null
      destination_port_range       = null
      destination_port_ranges      = ["443", "636", "389", "5986"]
      direction                    = "Outbound"
      priority                     = 1002
      protocol                     = "Tcp"
      source_address_prefix        = "VirtualNetwork"
      source_address_prefixes      = null
      source_port_range            = "*"
      source_port_ranges           = null
    }
    Azure_Backup_OutBound = {
      access                       = "Allow"
      destination_address_prefix   = "AzureBackup"
      destination_address_prefixes = null
      destination_port_range       = null
      destination_port_ranges      = ["80", "443"]
      direction                    = "Outbound"
      priority                     = 1003
      protocol                     = "Tcp"
      source_address_prefix        = "VirtualNetwork"
      source_address_prefixes      = null
      source_port_range            = "*"
      source_port_ranges           = null
    }
    Azure_EventHub_AustraliaEast_OutBound = {
      access                       = "Allow"
      destination_address_prefix   = "EventHub.AustraliaEast"
      destination_address_prefixes = null
      destination_port_range       = "443"
      destination_port_ranges      = null
      direction                    = "Outbound"
      priority                     = 1010
      protocol                     = "Tcp"
      source_address_prefix        = "VirtualNetwork"
      source_address_prefixes      = null
      source_port_range            = "*"
      source_port_ranges           = null
    }
    Azure_EventHub_AustraliaSouthEast_OutBound = {
      access                       = "Allow"
      destination_address_prefix   = "EventHub.AustraliaSoutheast"
      destination_address_prefixes = null
      destination_port_range       = "443"
      destination_port_ranges      = null
      direction                    = "Outbound"
      priority                     = 1011
      protocol                     = "Tcp"
      source_address_prefix        = "VirtualNetwork"
      source_address_prefixes      = null
      source_port_range            = "*"
      source_port_ranges           = null
    }
    Azure_LoadBalancer_InBound = {
      access                       = "Allow"
      destination_address_prefix   = "*"
      destination_address_prefixes = null
      destination_port_range       = null
      destination_port_ranges      = ["80", "443", "8080"]
      direction                    = "Inbound"
      priority                     = 1001
      protocol                     = "*"
      source_address_prefix        = "AzureLoadBalancer"
      source_address_prefixes      = null
      source_port_range            = "*"
      source_port_ranges           = null
    }
    Azure_Monitor_OutBound = {
      access                       = "Allow"
      destination_address_prefix   = "AzureMonitor"
      destination_address_prefixes = null
      destination_port_range       = "443"
      destination_port_ranges      = null
      direction                    = "Outbound"
      priority                     = 1005
      protocol                     = "*"
      source_address_prefix        = "VirtualNetwork"
      source_address_prefixes      = null
      source_port_range            = "*"
      source_port_ranges           = null
    }
    Azure_ServiceFabric_InBound = {
      access                       = "Allow"
      destination_address_prefix   = "*"
      destination_address_prefixes = null
      destination_port_range       = "*"
      destination_port_ranges      = null
      direction                    = "Inbound"
      priority                     = 1002
      protocol                     = "*"
      source_address_prefix        = "ServiceFabric"
      source_address_prefixes      = null
      source_port_range            = "*"
      source_port_ranges           = null
    }
    Azure_ServiceFabric_OutBound = {
      access                       = "Allow"
      destination_address_prefix   = "ServiceFabric"
      destination_address_prefixes = null
      destination_port_range       = "*"
      destination_port_ranges      = null
      direction                    = "Outbound"
      priority                     = 1004
      protocol                     = "Tcp"
      source_address_prefix        = "*"
      source_address_prefixes      = null
      source_port_range            = "*"
      source_port_ranges           = null
    }
    Azure_Service_IP_OutBound = {
      access                       = "Allow"
      destination_address_prefix   = "168.63.129.16"
      destination_address_prefixes = null
      destination_port_range       = null
      destination_port_ranges      = ["80", "443", "32526"]
      direction                    = "Outbound"
      priority                     = 1007
      protocol                     = "*"
      source_address_prefix        = "VirtualNetwork"
      source_address_prefixes      = null
      source_port_range            = "*"
      source_port_ranges           = null
    }
    Azure_SiteRecovery_OutBound = {
      access                       = "Allow"
      destination_address_prefix   = "AzureSiteRecovery"
      destination_address_prefixes = null
      destination_port_range       = "443"
      destination_port_ranges      = null
      direction                    = "Outbound"
      priority                     = 1009
      protocol                     = "Tcp"
      source_address_prefix        = "VirtualNetwork"
      source_address_prefixes      = null
      source_port_range            = "*"
      source_port_ranges           = null
    }
    Azure_Storage_AustraliaEast_OutBound = {
      access                       = "Allow"
      destination_address_prefix   = "Storage.AustraliaEast"
      destination_address_prefixes = null
      destination_port_range       = null
      destination_port_ranges      = ["80", "443", "445"]
      direction                    = "Outbound"
      priority                     = 1000
      protocol                     = "Tcp"
      source_address_prefix        = "VirtualNetwork"
      source_address_prefixes      = null
      source_port_range            = "*"
      source_port_ranges           = null
    }
    Azure_Storage_AustraliaSouthEast_OutBound = {
      access                       = "Allow"
      destination_address_prefix   = "Storage.AustraliaSoutheast"
      destination_address_prefixes = null
      destination_port_range       = null
      destination_port_ranges      = ["80", "443", "445"]
      direction                    = "Outbound"
      priority                     = 1001
      protocol                     = "Tcp"
      source_address_prefix        = "VirtualNetwork"
      source_address_prefixes      = null
      source_port_range            = "*"
      source_port_ranges           = null
    }
    Azure_Storage_OutBound = {
      access                       = "Allow"
      destination_address_prefix   = "Storage"
      destination_address_prefixes = null
      destination_port_range       = null
      destination_port_ranges      = ["80", "443", "445"]
      direction                    = "Outbound"
      priority                     = 1008
      protocol                     = "Tcp"
      source_address_prefix        = "VirtualNetwork"
      source_address_prefixes      = null
      source_port_range            = "*"
      source_port_ranges           = null
    }
    Default_Deny_InBound_Override = {
      access                       = "Deny"
      destination_address_prefix   = "*"
      destination_address_prefixes = null
      destination_port_range       = "*"
      destination_port_ranges      = null
      direction                    = "Inbound"
      priority                     = 4096
      protocol                     = "*"
      source_address_prefix        = "*"
      source_address_prefixes      = null
      source_port_range            = "*"
      source_port_ranges           = null
    }
    Default_Deny_OutBound_Override = {
      access                       = "Deny"
      destination_address_prefix   = "*"
      destination_address_prefixes = null
      destination_port_range       = "*"
      destination_port_ranges      = null
      direction                    = "Outbound"
      priority                     = 4096
      protocol                     = "*"
      source_address_prefix        = "*"
      source_address_prefixes      = null
      source_port_range            = "*"
      source_port_ranges           = null
    }
    EXPDC_Infrastructure_DC_Shared_InBound = {
      access                       = "Allow"
      destination_address_prefix   = "VirtualNetwork"
      destination_address_prefixes = null
      destination_port_range       = "*"
      destination_port_ranges      = null
      direction                    = "Inbound"
      priority                     = 1010
      protocol                     = "*"
      source_address_prefix        = null
      source_address_prefixes      = ["10.254.150.64/26", "168.217.20.0/24", "168.217.30.160/28", "168.217.38.0/24"]
      source_port_range            = "*"
      source_port_ranges           = null
    }
    EXPDC_Infrastructure_DC_Shared_OutBound = {
      access                       = "Allow"
      destination_address_prefix   = null
      destination_address_prefixes = ["10.254.150.64/26", "168.217.20.0/24", "168.217.30.160/28", "168.217.38.0/24"]
      destination_port_range       = "*"
      destination_port_ranges      = null
      direction                    = "Outbound"
      priority                     = 1040
      protocol                     = "*"
      source_address_prefix        = "VirtualNetwork"
      source_address_prefixes      = null
      source_port_range            = "*"
      source_port_ranges           = null
    }
    Qualys_Datacenter_OutBound = {
      access                       = "Allow"
      destination_address_prefix   = null
      destination_address_prefixes = ["64.39.104.113", "154.59.121.74"]
      destination_port_range       = "443"
      destination_port_ranges      = null
      direction                    = "Outbound"
      priority                     = 880
      protocol                     = "Tcp"
      source_address_prefix        = "VirtualNetwork"
      source_address_prefixes      = null
      source_port_range            = "*"
      source_port_ranges           = null
    }
  }
}

variable "bastion_scale_units" {
  description = "Number of scale units for Bastion"
  type        = number
  default     = 2

  validation {
    condition     = var.bastion_scale_units >= 2 && var.bastion_scale_units <= 50
    error_message = "variable value does not match the validator"
  }
}

variable "bastion_sku" {
  description = "Azure Bastion SKU"
  type        = string
  default     = "Standard"

  validation {
    condition     = contains(["Basic", "Standard"], var.bastion_sku)
    error_message = "variable value does not match the validator"
  }
}

variable "billing_account_id" {
  type    = string
  default = "dec16774-c601-5453-a08b-a379a2e3babb:41771c56-e313-44be-b7f6-f2524886a640_2019-05-31"
}

variable "billing_account_name" {
  description = "Billing account name."
  type        = string
  default     = "Transaction Solutions Limited trading as Experteq"
}

variable "billing_profile_name" {
  description = "Billing profile name for MCA"
  type        = string
  default     = ""
}

variable "billing_scope" {
  description = "Full billing scope ID."
  type        = string
  default     = "/providers/Microsoft.Billing/billingAccounts/dec16774-c601-5453-a08b-a379a2e3babb:41771c56-e313-44be-b7f6-f2524886a640_2019-05-31/billingProfiles/MC3N-7DXX-BG7-PGB/invoiceSections/DKX6-VU5M-PJA-PGB"
}

variable "billing_type" {
  description = "Type of billing: MCA or MPA"
  type        = string
  default     = "MPA"
}

variable "brainboard_ips" {
  description = "Brainboard egress IP addresses allowed to access the tfstate storage account."
  type        = list(string)
  default = [
    "3.18.12.57",
    "3.19.117.9",
    "3.12.21.31",
    "3.140.65.244",
    "18.223.219.168",
    "3.139.254.14"
  ]
}

variable "brainboard_spn_object_id" {
  description = "Object ID of the Brainboard Service Principal for RBAC assignments."
  type        = string
  default     = "85832960-950d-4c04-abd0-3f25e1cf0532"

  validation {
    condition     = can(regex("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$", var.brainboard_spn_object_id))
    error_message = "Must be a valid GUID format."
  }
}

variable "brownfield_migration_end_date" {
  type    = string
  default = "2025-12-31T23:59:59Z"
}

variable "brownfield_resource_groups" {
  type    = map(any)
  default = {}
}

variable "brownfield_spoke_subscription_ids" {
  description = <<EOT
Brownfield spokes to onboard with full security + governance baseline.                                                                                                                                                                                                  
      Each entry triggers: MG placement, provider registration, Defender (x13),                                                                                                                                                                                               
      Sentinel connector, Lighthouse delegation, activity logs forwarding.                                                                                                                                                                                                    
      Archetype is required per subscription.                     
      Example: { analytics = { subscription_id = "xxxx-xxxx", archetype = "corp_nonprod" } }
EOT
  type = map(object({
    subscription_id    = string
    archetype          = string
    skip_activity_logs = optional(bool, false)
    skip_defender      = optional(bool, false)
  }))
  default = {
    analytics = {
      subscription_id    = "10f511e7-59c2-4db5-9237-bdd267ee328f"
      archetype          = "corp_nonprod"
      skip_activity_logs = true
    }
    data = {
      subscription_id    = "ab30100c-82dd-4b90-9058-dcc105c2d513"
      archetype          = "corp_nonprod"
      skip_activity_logs = true
    }
    connectivity = {
      subscription_id    = "daf63059-194f-45a3-8073-ee64c840ba4b"
      archetype          = "corp_nonprod"
      skip_activity_logs = true
      skip_defender      = true
    }
  }
}

variable "brownfield_subscriptions" {
  type    = map(any)
  default = {}
}

variable "client_firewall_app_rules" {
  description = "Shared application firewall rules per client, keyed by client prefix (e.g. 'cln', 'cto'). Deployed once per client via deploy_shared_firewall_app_rules flag."
  type = map(list(object({
    name              = string
    source_addresses  = list(string)
    destination_fqdns = list(string)
    protocols = list(object({
      type = string
      port = number
    }))
  })))
  default = {
    aaa = [{
      destination_fqdns = ["mcr.microsoft.com", "*.data.mcr.microsoft.com"]
      name              = "Allow_AKSMicrosoftContainerRegistry_Outbound"
      protocols = [{
        port = 443
        type = "Https"
      }]
      source_addresses = ["172.18.132.0/27", "172.18.140.0/27"]
      }, {
      destination_fqdns = ["management.azure.com"]
      name              = "Allow_AKSKubernetesOperations_Outbound"
      protocols = [{
        port = 443
        type = "Https"
      }]
      source_addresses = ["172.18.132.0/27", "172.18.140.0/27"]
      }, {
      destination_fqdns = ["login.microsoftonline.com"]
      name              = "Allow_AKSEntraAuth_Outbound"
      protocols = [{
        port = 443
        type = "Https"
      }]
      source_addresses = ["172.18.132.0/27", "172.18.140.0/27"]
      }, {
      destination_fqdns = ["packages.microsoft.com"]
      name              = "Allow_AKSMicrosoftPackages_Outbound"
      protocols = [{
        port = 443
        type = "Https"
      }]
      source_addresses = ["172.18.132.0/27", "172.18.140.0/27"]
      }, {
      destination_fqdns = ["acs-mirror.azureedge.net", "packages.aks.azure.com"]
      name              = "Allow_AKSKubernetesDownloads_Outbound"
      protocols = [{
        port = 443
        type = "Https"
      }]
      source_addresses = ["172.18.132.0/27", "172.18.140.0/27"]
      }, {
      destination_fqdns = ["api.nuget.org", "pkgs.dev.azure.com"]
      name              = "Allow_AKSNuGetPackages_Outbound"
      protocols = [{
        port = 443
        type = "Https"
      }]
      source_addresses = ["172.18.132.0/27", "172.18.140.0/27"]
      }, {
      destination_fqdns = ["github.com", "objects.githubusercontent.com"]
      name              = "Allow_AKSGitHub_Outbound"
      protocols = [{
        port = 443
        type = "Https"
      }]
      source_addresses = ["172.18.132.0/27", "172.18.140.0/27"]
      }, {
      destination_fqdns = ["*.grafana.com"]
      name              = "Allow_AKSGrafana_Outbound"
      protocols = [{
        port = 443
        type = "Https"
      }]
      source_addresses = ["172.18.132.0/27", "172.18.140.0/27"]
      }, {
      destination_fqdns = ["acme-v02.api.letsencrypt.org", "quay.io/jetstack"]
      name              = "Allow_AKSLetsEncrypt_Outbound"
      protocols = [{
        port = 443
        type = "Https"
      }]
      source_addresses = ["172.18.132.0/27", "172.18.140.0/27"]
      }, {
      destination_fqdns = ["cluedinprod.azurecr.io"]
      name              = "Allow_AKSClientContainerRegistry_Outbound"
      protocols = [{
        port = 443
        type = "Https"
      }]
      source_addresses = ["172.18.132.0/27", "172.18.140.0/27"]
      }, {
      destination_fqdns = ["billing.cluedin.com"]
      name              = "Allow_AKSClientLicensing_Outbound"
      protocols = [{
        port = 443
        type = "Https"
      }]
      source_addresses = ["172.18.132.0/27", "172.18.140.0/27"]
      }, {
      destination_fqdns = ["cluedin-io.github.io"]
      name              = "Allow_JumpClientHelmRepo_Outbound"
      protocols = [{
        port = 443
        type = "Https"
      }]
      source_addresses = ["172.18.132.32/27", "172.18.140.32/27"]
      }, {
      destination_fqdns = ["community.chocolatey.org", "chocolatey.org"]
      name              = "Allow_JumpChocolatey_Outbound"
      protocols = [{
        port = 443
        type = "Https"
      }]
      source_addresses = ["172.18.132.32/27", "172.18.140.32/27"]
      }, {
      destination_fqdns = ["get.helm.sh"]
      name              = "Allow_JumpHelmDownloads_Outbound"
      protocols = [{
        port = 443
        type = "Https"
      }]
      source_addresses = ["172.18.132.32/27", "172.18.140.32/27"]
      }, {
      destination_fqdns = ["aka.ms"]
      name              = "Allow_JumpMSRedirection_Outbound"
      protocols = [{
        port = 443
        type = "Https"
      }]
      source_addresses = ["172.18.132.32/27", "172.18.140.32/27"]
      }, {
      destination_fqdns = ["dl.k8s.io"]
      name              = "Allow_JumpKubernetesCLI_Outbound"
      protocols = [{
        port = 443
        type = "Https"
      }]
      source_addresses = ["172.18.132.32/27", "172.18.140.32/27"]
    }]
  }
}

variable "client_firewall_net_rules" {
  description = "Network firewall rules per client and environment. Uses subnet keys resolved against var.spokes."
  type = map(map(list(object({
    name                   = string
    protocols              = list(string)
    destination_ports      = list(string)
    source_subnet_key      = string
    destination_subnet_key = string
  }))))
  default = {
    aaa = {
      dev = [{
        destination_ports      = ["443"]
        destination_subnet_key = "aks"
        name                   = "Allow_Jump_To_AKS"
        protocols              = ["TCP"]
        source_subnet_key      = "jmp"
      }]
      prod = [{
        destination_ports      = ["443"]
        destination_subnet_key = "aks"
        name                   = "Allow_Jump_To_AKS"
        protocols              = ["TCP"]
        source_subnet_key      = "jmp"
      }]
    }
  }
}

variable "cloudflare_install_content_hub_solution" {
  description = "Install the Cloudflare Content Hub solution (connector definition, parser, workbook, rule templates) from Terraform. Set to false when the solution is installed manually on the workspace. Only used when sentinel_data_connectors.cloudflare = true."
  type        = bool
  default     = false
}

variable "cloudflare_logpush_allowed_ips" {
  description = "Cloudflare Logpush egress IP ranges allowed on the storage account. Empty list = public endpoint (SAS-only protection)."
  type        = list(string)
  default     = []
}

variable "cloudflare_sentinel_sp_object_id" {
  description = "Object ID of the service principal of Microsoft first-party app 4f05ce56-95b6-4612-9d98-a45c8cc33f9f (Sentinel Blob connector). Retrieve it with: az ad sp show --id 4f05ce56-95b6-4612-9d98-a45c8cc33f9f --query id -o tsv. Required when sentinel_data_connectors.cloudflare = true."
  type        = string
  default     = ""
}

variable "cloudflare_storage_account_name" {
  description = "Globally unique name of the storage account receiving Cloudflare Logpush logs (3-24 lowercase alphanumeric characters)."
  type        = string
  default     = "xxxpaea1stacfcn01"

  validation {
    condition     = var.cloudflare_storage_account_name == "" || can(regex("^[a-z0-9]{3,24}$", var.cloudflare_storage_account_name))
    error_message = "Storage account name must be 3-24 lowercase alphanumeric characters."
  }
}

variable "connectivity_cost_center" {
  description = "Cost center for Connectivity billing used in the tag "
  type        = string
  default     = "ISV"
}

variable "connectivity_environment" {
  description = "Environment for Connectivity (Production, NonProduction, Sandbox)"
  type        = string
  default     = "Production"

  validation {
    condition     = contains(["Production", "NonProduction", "Sandbox"], var.connectivity_environment)
    error_message = "variable value does not match the validator"
  }
}

variable "connectivity_owner" {
  description = "Owner of Connectivity resources"
  type        = string
  default     = "CloudOps Team"
}

variable "connectivity_project_name" {
  description = "Project name for Connectivity tagging"
  type        = string
  default     = "ALZ-Australia"
}

variable "connectivity_resource_groups" {
  description = "Resource groups to create in subscriptions. Key format: subscription_key.rg_key"
  type = map(object({
    location = optional(string, null)
    tags     = optional(map(string), {})
  }))
  default = {
    "connectivity.dns-aue" = {
      location = "australiaeast"
      tags = {
        Criticality = "High"
        NetworkType = "Hub"
        Purpose     = "Private DNS Zones"
        Region      = "Primary"
      }
    }
    "connectivity.dns-ause" = {
      location = "australiasoutheast"
      tags = {
        Criticality = "High"
        NetworkType = "Hub"
        Purpose     = "Private DNS Zones"
        Region      = "DR"
      }
    }
    "connectivity.network-aue" = {
      location = "australiaeast"
      tags = {
        Criticality = "Critical"
        NetworkType = "Hub"
        Purpose     = "Hub Virtual Network"
        Region      = "Primary"
      }
    }
    "connectivity.network-ause" = {
      location = "australiasoutheast"
      tags = {
        Criticality = "Critical"
        NetworkType = "Hub"
        Purpose     = "Hub Virtual Network"
        Region      = "DR"
      }
    }
    "identity.monitoring" = {
      location = null
      tags = {
        Criticality = "High"
        Purpose     = "Monitoring & Alerts"
      }
    }
    "management.automation" = {
      location = null
      tags = {
        Criticality = "High"
        Purpose     = "Automation Account"
      }
    }
    "management.monitoring" = {
      location = null
      tags = {
        Criticality = "Critical"
        Purpose     = "Log Analytics"
      }
    }
    "management.tfstate" = {
      location = "australiaeast"
      tags = {
        Criticality = "High"
        Environment = "Production"
        Purpose     = "TerraformState"
      }
    }
    "sandbox-innovation.dev" = {
      location = null
      tags = {
        Purpose = "Development"
      }
    }
    "sandbox-innovation.poc" = {
      location = null
      tags = {
        Purpose = "POC"
      }
    }
    "security.sentinel" = {
      location = "australiaeast"
      tags = {
        Criticality = "Critical"
        Purpose     = "Microsoft Sentinel"
      }
    }
  }
}

variable "connectivity_tags" {
  description = "Tags for Connectivity layer resources"
  type        = map(string)
  default = {
    Layer     = "Connectivity"
    ManagedBy = "Terraform"
  }
}

variable "create_default_action_groups" {
  description = "Create default action groups (Critical, Warning, Info)."
  type        = bool
  default     = true
}

variable "create_default_alerts" {
  description = "Create default alerts."
  type        = bool
  default     = true
}

variable "create_default_linux_config" {
  description = "Create default Linux maintenance configuration."
  type        = bool
  default     = true
}

variable "create_default_windows_config" {
  description = "Create default Windows maintenance configuration."
  type        = bool
  default     = true
}

variable "create_role_assignments" {
  type    = bool
  default = true
}

variable "criticality" {
  description = "Business criticality: Critical, High, Medium, Low."
  type        = string
  default     = "Critical"
}

variable "custom_action_groups" {
  description = "Custom action groups configuration."
  type        = any
  default     = {}
}

variable "custom_activity_log_alerts" {
  description = "Custom activity log alerts."
  type        = any
  default     = {}
}

variable "custom_landing_zone_children" {
  description = "Map of custom child management groups under Landing Zones."
  type = map(object({
    display_name = string
  }))
  default = {}
}

variable "custom_log_query_alerts" {
  description = "Custom log query alerts to pass to M04 module."
  type = map(object({
    description                       = optional(string, "Custom Log Query Alert")
    enabled                           = optional(bool, true)
    location                          = optional(string, "australiaeast")
    scopes                            = list(string)
    severity_level                    = optional(number, 2)
    evaluation_frequency              = optional(string, "PT5M")
    window_duration                   = optional(string, "PT15M")
    query                             = string
    threshold                         = optional(number, 0)
    operator                          = optional(string, "GreaterThan")
    time_aggregation_method           = optional(string, "Count")
    metric_measure_column             = optional(string, null)
    resource_id_column                = optional(string, null)
    auto_mitigation_enabled           = optional(bool, true)
    workspace_alerts_storage_enabled  = optional(bool, false)
    skip_query_validation             = optional(bool, false)
    mute_actions_after_alert_duration = optional(string, null)
    dimension = optional(list(object({
      name     = string
      operator = string
      values   = list(string)
    })), [])
    failing_periods = optional(object({
      minimum_failing_periods_to_trigger_alert = number
      number_of_evaluation_periods             = number
    }), null)
    severity         = optional(string, "warning")
    action_group_ids = optional(list(string), [])
  }))
  default = {}
}

variable "custom_metric_alerts" {
  description = "Custom metric alerts."
  type        = any
  default     = {}
}

variable "custom_platform_children" {
  description = "Map of custom child management groups under Platform."
  type = map(object({
    display_name = string
  }))
  default = {}
}

variable "custom_policy_definitions" {
  type    = map(any)
  default = {}
}

variable "custom_policy_set_definitions" {
  type    = map(any)
  default = {}
}

variable "customer_name" {
  description = "Customer name for MPA billing"
  type        = string
  default     = "f99285bf-47be-4ab5-960b-9d39f69284ee"
}

variable "data_classification" {
  description = "Data classification: Public, Internal, Confidential, Restricted."
  type        = string
  default     = "Internal"
}

variable "dcr_custom_app_log_patterns" {
  description = "File patterns for custom application logs (DCR #10)."
  type        = list(string)
  default     = ["C:\\Logs\\myapp\\*.log", "C:\\AppLogs\\*.txt"]
}

variable "dcr_custom_configurations" {
  description = "Custom DCR configurations."
  type        = any
  default     = {}
}

variable "dcr_iis_log_directories" {
  description = "IIS log directories to monitor for DCR #7 (Windows IIS Logs)."
  type        = list(string)
  default     = ["C:\\inetpub\\logs\\LogFiles"]
}

variable "dcr_linux_perf_sampling_frequency" {
  description = "Sampling frequency for Linux performance counters."
  type        = number
  default     = 60
}

variable "dcr_windows_perf_sampling_frequency" {
  description = "Sampling frequency for Windows performance counters."
  type        = number
  default     = 60
}

variable "default_email_receivers" {
  description = "Default email receivers for action groups."
  type = list(object({
    name          = string
    email_address = string
  }))
  default = [{ "email_address" : "devsecops@experteq.com", "name" : "DevSecOps" }]
}

variable "default_location" {
  description = "Default Azure region."
  type        = string
  default     = "australiaeast"
}

variable "default_role_assignments" {
  description = "Default RBAC for all subscriptions."
  type        = any
  default     = null
}

variable "default_timezone" {
  description = "Default timezone for schedules."
  type        = string
  default     = "AUS Eastern Standard Time"
}

variable "default_webhook_url" {
  description = "Default webhook URL (e.g., Teams)."
  type        = string
  default     = ""
}

variable "defender_plans" {
  description = "List of Defender plan keys to enable. Default enables all 14 plans."
  type        = list(string)
  default     = ["cspm", "servers", "appsvc", "storage", "containers", "keyvault", "arm", "dns", "sqldb", "sqlvm", "ossdb", "cosmosdb", "api", "ai"]
}

variable "denied_resource_types" {
  type    = list(string)
  default = ["Microsoft.ClassicCompute/virtualMachines", "Microsoft.ClassicNetwork/virtualNetworks", "Microsoft.ClassicStorage/storageAccounts"]
}

variable "department" {
  description = "Department for F03 tags."
  type        = string
  default     = null
}

variable "deploy_ama_dcr_policies" {
  description = "Deploy AMA and DCR association policies for Arc-enabled machines at Root MG."
  type        = bool
  default     = true
}

variable "deploy_archetype_initiatives" {
  type    = bool
  default = true
}

variable "deploy_asr_alerts" {
  description = "Deploy Azure Site Recovery (ASR) monitoring alerts. Set to false if ASR is not used."
  type        = bool
  default     = false
}

variable "deploy_backup_initiative" {
  type    = bool
  default = true
}

variable "deploy_bastion" {
  description = "Deploy Azure Bastion Host in the hub network (AzureBastionSubnet, Public IP, NSG)."
  type        = bool
  default     = true
}

variable "deploy_caf_assignments" {
  type    = bool
  default = true
}

variable "deploy_caf_initiatives" {
  type    = bool
  default = true
}

variable "deploy_caf_policies" {
  type    = bool
  default = true
}

variable "deploy_connectivity" {
  description = "Deploy Connectivity layer (Hub VNets, Firewall, etc.)"
  type        = bool
  default     = false
}

variable "deploy_connectivity_diagnostics" {
  type    = bool
  default = false
}

variable "deploy_connectivity_resource_groups" {
  type    = bool
  default = true
}

variable "deploy_corp_landing_zones" {
  description = "Deploy Corp landing zone archetypes."
  type        = bool
  default     = true
}

variable "deploy_cost_initiative" {
  type    = bool
  default = true
}

variable "deploy_decommissioned_mg" {
  description = "Deploy the Decommissioned management group."
  type        = bool
  default     = true
}

variable "deploy_default_runbooks" {
  description = "Deploy default runbooks (Start/Stop VMs, Cleanup)."
  type        = bool
  default     = true
}

variable "deploy_default_schedules" {
  description = "Deploy default schedules."
  type        = bool
  default     = true
}

variable "deploy_defender_for_cloud" {
  description = "Enable Microsoft Defender for Cloud plans via DeployIfNotExists policies at Root MG."
  type        = bool
  default     = true
}

variable "deploy_defender_remediation" {
  description = "Create remediation tasks for Defender plans on existing subscriptions."
  type        = bool
  default     = true
}

variable "deploy_deny_resource_types" {
  description = "Deploy CAF recommended deny resource type policies per management group scope."
  type        = bool
  default     = true
}

variable "deploy_exemptions" {
  type    = bool
  default = false
}

variable "deploy_firewall_dnat_rules" {
  description = "Deploy DNAT rule collection group (P:100) on the global firewall policy. Enable when inbound NAT rules are needed (e.g. exposing on-prem services through the firewall)."
  type        = bool
  default     = false
}

variable "deploy_governance_initiative" {
  type    = bool
  default = true
}

variable "deploy_hub_vnet_flow_log" {
  description = "Deploy VNet Flow Log on the hub VNet (connectivity subscription)."
  type        = bool
  default     = false
}

variable "deploy_identity_initiative" {
  type    = bool
  default = true
}

variable "deploy_landing_zones_mg" {
  description = "Deploy the Landing Zones management group and its children."
  type        = bool
  default     = true
}

variable "deploy_law_table_retention_policy" {
  description = "Deploy DeployIfNotExists policy to enforce totalRetentionInDays on all LAW tables."
  type        = bool
  default     = true
}

variable "deploy_m01_log_analytics" {
  description = "Deploy M01 Log Analytics Workspace."
  type        = bool
  default     = true
}

variable "deploy_m01_log_analytics_monitor" {
  description = "Deploy the monitoring Log Analytics Workspace in the management subscription."
  type        = bool
  default     = false
}

variable "deploy_m02_automation" {
  description = "Deploy M02 Automation Account."
  type        = bool
  default     = true
}

variable "deploy_m03_action_groups" {
  description = "Deploy M03 Action Groups."
  type        = bool
  default     = true
}

variable "deploy_m04_alerts" {
  description = "Deploy M04 Monitor Alerts."
  type        = bool
  default     = true
}

variable "deploy_m06_update_management" {
  description = "Deploy M06 Update Management."
  type        = bool
  default     = true
}

variable "deploy_m07_dcr" {
  description = "Deploy M07 Data Collection Rules."
  type        = bool
  default     = true
}

variable "deploy_m08_diagnostics_storage" {
  description = "Deploy M08 Diagnostics Storage Account."
  type        = bool
  default     = true
}

variable "deploy_m08_diagnostics_storage_ase" {
  description = "Deploy a diagnostics storage account in Australia Southeast for cross-region diagnostic settings"
  type        = bool
  default     = true
}

variable "deploy_monitoring_initiative" {
  type    = bool
  default = true
}

variable "deploy_network_initiative" {
  type    = bool
  default = true
}

variable "deploy_online_landing_zones" {
  description = "Deploy Online landing zone archetypes."
  type        = bool
  default     = true
}

variable "deploy_platform_mg" {
  description = "Deploy the Platform management group and its children."
  type        = bool
  default     = true
}

variable "deploy_policy_assignments" {
  description = "Enable G03 policy assignments module"
  type        = bool
  default     = false
}

variable "deploy_prod_nonprod_separation" {
  description = "Create separate Prod and NonProd management groups for each archetype."
  type        = bool
  default     = true
}

variable "deploy_resource_lock" {
  description = "Deploy lock to ressource group"
  type        = bool
  default     = false
}

variable "deploy_s02_sentinel" {
  type    = bool
  default = true
}

variable "deploy_sandbox_mg" {
  description = "Deploy the Sandbox management group under Landing Zones."
  type        = bool
  default     = true
}

variable "deploy_security_initiative" {
  type    = bool
  default = true
}

variable "deploy_sentinel_powerbi" {
  description = "Enable the Microsoft Sentinel Power BI data connector. Requires Sentinel (var.deploy_s02_sentinel) to be enabled."
  type        = bool
  default     = false
}

variable "deploy_spoke_vnet_flow_logs" {
  description = "Deploy VNet Flow Logs on spoke VNets (primary + additional) via L02."
  type        = bool
  default     = false
}

variable "deploy_spokes" {
  description = "Deploy spoke/client landing zones (ClientLZ modules, spoke peerings, spoke firewall rules, spoke flow logs, spoke diagnostics). When false, only the baseline ALZ platform is deployed."
  type        = bool
  default     = true
}

variable "deploy_tfstate_storage" {
  description = "Deploy Terraform state storage account in Management subscription."
  type        = bool
  default     = true
}

variable "deploy_waf_policies" {
  description = "Include WAF policies in Online initiatives. False when using external WAF (Cloudflare)."
  type        = bool
  default     = true
}

variable "deployment_mode" {
  description = "Deployment mode: greenfield, brownfield, or hybrid"
  type        = any
  default     = "hybrid"
}

variable "diagnostic_settings_config" {
  description = "Diagnostic settings configuration."
  type = object({
    logs_retention_days            = number
    metrics_retention_days         = number
    log_analytics_destination_type = string
  })
  default = {
    logs_retention_days            = 365
    metrics_retention_days         = 365
    log_analytics_destination_type = "Dedicated"
  }
}

variable "diagnostics_storage_access_tier" {
  description = "Storage access tier."
  type        = string
  default     = "Hot"
}

variable "diagnostics_storage_account_kind" {
  description = "Storage account kind."
  type        = string
  default     = "StorageV2"
}

variable "diagnostics_storage_account_tier" {
  description = "Storage account tier."
  type        = string
  default     = "Standard"
}

variable "diagnostics_storage_additional_containers" {
  description = "Additional containers to create."
  type = map(object({
    name = string
  }))
  default = {}
}

variable "diagnostics_storage_blob_retention_days" {
  description = "Blob soft delete retention days."
  type        = number
  default     = 7
}

variable "diagnostics_storage_change_feed_enabled" {
  description = "Enable change feed."
  type        = bool
  default     = false
}

variable "diagnostics_storage_change_feed_retention_days" {
  description = "Change feed retention days."
  type        = number
  default     = 7
}

variable "diagnostics_storage_container_retention_days" {
  description = "Container soft delete retention days."
  type        = number
  default     = 7
}

variable "diagnostics_storage_create_default_containers" {
  description = "Create default containers."
  type        = bool
  default     = true
}

variable "diagnostics_storage_delete_days" {
  description = "Days before deletion."
  type        = number
  default     = 400
}

variable "diagnostics_storage_enable_lifecycle" {
  description = "Enable lifecycle management."
  type        = bool
  default     = true
}

variable "diagnostics_storage_infrastructure_encryption" {
  description = "Enable infrastructure encryption."
  type        = bool
  default     = false
}

variable "diagnostics_storage_lifecycle_rules" {
  description = "Custom lifecycle rules."
  type        = any
  default     = {}
}

variable "diagnostics_storage_min_tls_version" {
  description = "Minimum TLS version."
  type        = string
  default     = "TLS1_2"
}

variable "diagnostics_storage_network_rules" {
  description = "Network rules for storage account."
  type = object({
    default_action             = string
    bypass                     = list(string)
    ip_rules                   = list(string)
    virtual_network_subnet_ids = list(string)
  })
  default = {
    default_action             = "Allow"
    bypass                     = ["AzureServices", "Logging", "Metrics"]
    ip_rules                   = []
    virtual_network_subnet_ids = []
  }
}

variable "diagnostics_storage_public_network_access" {
  description = "Enable public network access."
  type        = bool
  default     = true
}

variable "diagnostics_storage_replication_type" {
  description = "Storage replication type (null = auto based on env)."
  type        = string
  default     = "LRS"
}

variable "diagnostics_storage_shared_access_key_enabled" {
  description = "Enable shared access key."
  type        = bool
  default     = true
}

variable "diagnostics_storage_tier_to_archive_days" {
  description = "Days before tiering to archive."
  type        = number
  default     = 401
}

variable "diagnostics_storage_tier_to_cool_days" {
  description = "Days before tiering to cool."
  type        = number
  default     = 90
}

variable "diagnostics_storage_versioning_enabled" {
  description = "Enable blob versioning."
  type        = bool
  default     = false
}

variable "disable_default_dcrs" {
  description = "Disable default DCR configurations."
  type        = bool
  default     = false
}

variable "dns_forward_zones" {
  description = "DNS forwarding zones to on-premises"
  type = map(object({
    domain_name              = string
    destination_ip_addresses = map(string)
  }))
  default = {}
}

variable "dns_servers_onprem" {
  description = "On-premises DNS server IPs"
  type        = list(string)
  default     = []
}

variable "dynamic_scope_assignments" {
  description = "Dynamic scope assignments."
  type        = any
  default     = {}
}

variable "enable_appgw_expansion_subnet" {
  description = "Enable AppGatewaySubnet-Expansion in Hub AUE (reserved for future use)."
  type        = bool
  default     = false
}

variable "enable_application_gateway" {
  description = "Enable Application Gateway deployment"
  type        = bool
  default     = false
}

variable "enable_backup_policies" {
  type    = bool
  default = true
}

variable "enable_brownfield_exemptions" {
  type    = bool
  default = false
}

variable "enable_cost_policies" {
  type    = bool
  default = true
}

variable "enable_dcr_associations" {
  description = "Enable DCR associations (false = use Azure Policy)."
  type        = bool
  default     = false
}

variable "enable_dcr_cost_optimization" {
  description = "Enable DCR cost optimization transforms."
  type        = bool
  default     = true
}

variable "enable_ddos_protection" {
  description = "Enable DDoS Protection (disabled if using Cloudflare)"
  type        = bool
  default     = false
}

variable "enable_diagnostic_settings" {
  description = "Enable diagnostic settings for management resources."
  type        = bool
  default     = true
}

variable "enable_dns_resolver" {
  description = "Deploy Azure Private DNS Resolver in hub virtual networks"
  type        = bool
  default     = true
}

variable "enable_expressroute_gateway" {
  description = "Enable ExpressRoute Gateway"
  type        = bool
  default     = false
}

variable "enable_fw_management_subnet" {
  description = "Enable AzureFirewallManagementSubnet in Hub AUE (reserved for future use)."
  type        = bool
  default     = false
}

variable "enable_la_linked_storage" {
  description = "Enable Log Analytics linked storage accounts."
  type        = bool
  default     = false
}

variable "enable_lifecycle_policies" {
  type    = bool
  default = true
}

variable "enable_lighthouse" {
  description = "Enable Azure Lighthouse MSP delegation (M10)."
  type        = bool
  default     = false
}

variable "enable_log_analytics_dr" {
  description = "Enable cross-region Log Analytics workspace for DR."
  type        = bool
  default     = false
}

variable "enable_m01_archive_to_storage" {
  description = "Enable Log Analytics archive to storage."
  type        = bool
  default     = false
}

variable "enable_m08_self_diagnostics" {
  description = "Enable diagnostic settings for M08 storage account."
  type        = bool
  default     = true
}

variable "enable_monitoring_policies" {
  type    = bool
  default = true
}

variable "enable_network_policies" {
  type    = bool
  default = true
}

variable "enable_platform_management_subnet" {
  description = "Enable Platform-Management subnet in Hub AUE (reserved for future use)."
  type        = bool
  default     = false
}

variable "enable_private_link_endpoints_subnet" {
  description = "Enable PrivateLinkEndpoints subnet in Hub AUE (reserved for future use)."
  type        = bool
  default     = false
}

variable "enable_remediation" {
  description = "Enable post-deployment policy remediation wave (diag settings + Defender). Set true after first full apply."
  type        = bool
  default     = false
}

variable "enable_resource_provider_registration" {
  description = "Enable resource provider registration on spoke subscriptions. Set to false if providers are already registered or managed externally."
  type        = bool
  default     = false
}

variable "enable_route_server_subnet" {
  description = "Enable RouteServerSubnet in Hub AUE (reserved for future use)."
  type        = bool
  default     = false
}

variable "enable_sandbox_exemptions" {
  type    = bool
  default = false
}

variable "enable_secondary_region" {
  description = "Enable deployment of secondary region (Australia Southeast) DR infrastructure."
  type        = bool
  default     = false
}

variable "enable_security_policies" {
  type    = bool
  default = true
}

variable "enable_subscription_diagnostics" {
  description = "Enable Activity Log diagnostic settings on all subscriptions (→ LAW Sentinel)."
  type        = bool
  default     = false
}

variable "enable_subscription_placement" {
  type    = bool
  default = true
}

variable "enable_vpn_gateway" {
  description = "Enable VPN Gateway"
  type        = bool
  default     = false
}

variable "enable_waf" {
  description = "Enable Web Application Firewall (requires WAF_v2 SKU)"
  type        = bool
  default     = true
}

variable "environment" {
  description = "Environment: prod, nonprod, dev, test, uat, stg, sandbox."
  type        = string
  default     = "prod"

  validation {
    condition     = contains(["prod", "nonprod", "dev", "test", "uat", "stg", "sandbox"], var.environment)
    error_message = "variable value does not match the validator"
  }
}

variable "existing_subscriptions" {
  description = "Platform subscriptions to place into management groups (brownfield). Client spoke subscriptions are auto-merged from spoke_subscription_ids via local.all_existing_subscriptions — do NOT add client entries here."
  type = map(object({
    subscription_id = string
    archetype       = string
  }))
  default = {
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
}

variable "expensive_resource_types" {
  type    = list(string)
  default = ["Microsoft.Network/expressRouteCircuits", "Microsoft.Network/expressRouteGateways", "Microsoft.Sql/managedInstances", "Microsoft.Cache/redisEnterprise"]
}

variable "expressroute_gateway_sku" {
  description = "ExpressRoute Gateway SKU"
  type        = string
  default     = "ErGw1AZ"

  validation {
    condition     = contains(["Standard", "HighPerformance", "UltraPerformance", "ErGw1AZ", "ErGw2AZ", "ErGw3AZ"], var.expressroute_gateway_sku)
    error_message = "variable value does not match the validator"
  }
}

variable "firewall_baseline_application_rules" {
  description = "Platform baseline application firewall rules (FQDN/FQDN tags). Applied to all deployments via DefaultApplicationRuleCollectionGroup (P:300). Source addresses are injected from var.fw_platform_source_addresses. Each rule uses EITHER destination_fqdns OR destination_fqdn_tags (not both)."
  type = list(object({
    name                  = string
    destination_fqdns     = optional(list(string), [])
    destination_fqdn_tags = optional(list(string), [])
    protocols = list(object({
      type = string
      port = number
    }))
  }))
  default = [{ "destination_fqdn_tags" : ["WindowsUpdate"], "destination_fqdns" : [], "name" : "Allow_WindowsUpdates", "protocols" : [{ "port" : 443, "type" : "Https" }, { "port" : 80, "type" : "Http" }] }, { "destination_fqdn_tags" : ["AzureBackup"], "destination_fqdns" : [], "name" : "Allow_AzureBackup", "protocols" : [{ "port" : 443, "type" : "Https" }, { "port" : 80, "type" : "Http" }] }, { "destination_fqdn_tags" : [], "destination_fqdns" : ["rhui4-1.microsoft.com"], "name" : "Allow_Red Hat Update", "protocols" : [{ "port" : 443, "type" : "Https" }, { "port" : 80, "type" : "Http" }] }, { "destination_fqdn_tags" : ["WindowsDiagnostics"], "destination_fqdns" : [], "name" : "WindowsDiagnostics", "protocols" : [{ "port" : 443, "type" : "Https" }, { "port" : 80, "type" : "Http" }] }, { "destination_fqdn_tags" : [], "destination_fqdns" : ["x.cp.wd.microsoft.com", "wdcp.microsoft.com", "packages.microsoft.com", "winatp-gw-aue.microsoft.com", "australia.x.cp.wd.microsoft.com", "australia.smartscreen.microsoft.com", "australia.smartscreen-prod.microsoft.com", "nf.smartscreen.microsoft.com", "winatp-gw-aus.microsoft.com", "go.microsoft.com", "australia.cp.wd.microsoft.com", "definitionupdates.microsoft.com", "www.microsoft.com", "europe.smartscreen.microsoft.com", "europe.cp.wd.microsoft.com"], "name" : "Allow_Defender", "protocols" : [{ "port" : 443, "type" : "Https" }] }, { "destination_fqdn_tags" : [], "destination_fqdns" : ["winatp-gw-weu.microsoft.com", "winatp-gw-aue.microsoft.com", "winatp-gw-aus.microsoft.com"], "name" : "MicrosoftDefenderForEndpoint", "protocols" : [{ "port" : 443, "type" : "Https" }] }, { "destination_fqdn_tags" : [], "destination_fqdns" : ["config.edge.skype.com", "msedge.api.cdp.microsoft.com", "edge.microsoft.com"], "name" : "Allow_EdgeUpdates", "protocols" : [{ "port" : 443, "type" : "Https" }] }, { "destination_fqdn_tags" : [], "destination_fqdns" : ["*.azure-automation.net"], "name" : "Allow_AzureAutomation", "protocols" : [{ "port" : 443, "type" : "Https" }] }, { "destination_fqdn_tags" : [], "destination_fqdns" : ["*.wns.windows.com"], "name" : "Allow_WindowsNotifications", "protocols" : [{ "port" : 443, "type" : "Https" }] }, { "destination_fqdn_tags" : [], "destination_fqdns" : ["sv.symcd.com", "sf.symcd.com", "s2.symcb.com", "ts-crl.ws.symantec.com"], "name" : "Allow_Symantec", "protocols" : [{ "port" : 443, "type" : "Https" }, { "port" : 80, "type" : "Http" }] }, { "destination_fqdn_tags" : [], "destination_fqdns" : ["ocsp.thawte.com"], "name" : "Allow_Thawte", "protocols" : [{ "port" : 443, "type" : "Https" }, { "port" : 80, "type" : "Http" }] }, { "destination_fqdn_tags" : [], "destination_fqdns" : ["crl.certum.pl", "ccsca2021.crl.certum.pl", "sslcom.crl.certum.pl", "ccsca2021.ocsp-certum.com", "sslcom.ocsp-certum.com", "subca.ocsp-certum.com"], "name" : "Allow_Certum", "protocols" : [{ "port" : 443, "type" : "Https" }, { "port" : 80, "type" : "Http" }] }, { "destination_fqdn_tags" : [], "destination_fqdns" : ["ocsp.usertrust.com", "ocsp.comodoca.com", "ocsp.sectigo.com", "crl.usertrust.com", "crl.comodoca.com"], "name" : "Allow_OCSPSectigo", "protocols" : [{ "port" : 443, "type" : "Https" }, { "port" : 80, "type" : "Http" }] }, { "destination_fqdn_tags" : [], "destination_fqdns" : ["ocsp.entrust.net", "crl.entrust.net"], "name" : "Allow_Entrust", "protocols" : [{ "port" : 443, "type" : "Https" }, { "port" : 80, "type" : "Http" }] }, { "destination_fqdn_tags" : [], "destination_fqdns" : ["crls.ssl.com", "ocsps.ssl.com"], "name" : "Allow_SSLcom", "protocols" : [{ "port" : 443, "type" : "Https" }, { "port" : 80, "type" : "Http" }] }, { "destination_fqdn_tags" : [], "destination_fqdns" : ["crl.godaddy.com", "ocsp.godaddy.com"], "name" : "Allow_Goddady", "protocols" : [{ "port" : 443, "type" : "Https" }, { "port" : 80, "type" : "Http" }] }, { "destination_fqdn_tags" : [], "destination_fqdns" : ["api.cloudflare.com"], "name" : "Allow_To_Cloudflare", "protocols" : [{ "port" : 443, "type" : "Https" }, { "port" : 80, "type" : "Http" }] }, { "destination_fqdn_tags" : [], "destination_fqdns" : ["*.digicert.com", "ocsp.verisign.com"], "name" : "Allow_To_DigiCert", "protocols" : [{ "port" : 443, "type" : "Https" }, { "port" : 80, "type" : "Http" }] }]
}

variable "firewall_baseline_network_rules" {
  description = "Platform baseline network firewall rules (service tags, common infra). Applied to all deployments via DefaultNetworkRuleCollectionGroup (P:200). Source addresses are injected from var.fw_platform_source_addresses."
  type = list(object({
    name                  = string
    protocols             = list(string)
    destination_ports     = list(string)
    destination_addresses = list(string)
  }))
  default = [{ "destination_addresses" : ["AzureCloud"], "destination_ports" : ["1688"], "name" : "Windows Activation", "protocols" : ["TCP"] }, { "destination_addresses" : ["Storage.AustraliaEast"], "destination_ports" : ["80", "443", "445"], "name" : "Azure Storage.AustraliaEast", "protocols" : ["TCP"] }, { "destination_addresses" : ["Storage.AustraliaSouthEast"], "destination_ports" : ["80", "443", "445"], "name" : "Azure Storage.AustraliaSouthEast", "protocols" : ["TCP"] }, { "destination_addresses" : ["Storage"], "destination_ports" : ["80", "443", "445"], "name" : "Azure Storage", "protocols" : ["TCP"] }, { "destination_addresses" : ["AzureActiveDirectory"], "destination_ports" : ["443", "636", "389", "5986"], "name" : "Azure Active Directory", "protocols" : ["TCP"] }, { "destination_addresses" : ["AzureBackup"], "destination_ports" : ["80", "443"], "name" : "Azure Backup", "protocols" : ["TCP"] }, { "destination_addresses" : ["ServiceFabric"], "destination_ports" : ["*"], "name" : "Service Fabric", "protocols" : ["TCP"] }, { "destination_addresses" : ["AzureMonitor"], "destination_ports" : ["443"], "name" : "AzureMonitor", "protocols" : ["Any"] }, { "destination_addresses" : ["168.63.129.16"], "destination_ports" : ["80", "443", "32526"], "name" : "WireServer", "protocols" : ["Any"] }, { "destination_addresses" : ["AzureSiteRecovery"], "destination_ports" : ["443"], "name" : "AzureSiteRecovery", "protocols" : ["TCP"] }, { "destination_addresses" : ["EventHub.AustraliaEast"], "destination_ports" : ["443"], "name" : "EventHub.AustraliaEast", "protocols" : ["TCP"] }, { "destination_addresses" : ["EventHub.AustraliaSouthEast"], "destination_ports" : ["443"], "name" : "EventHub.AustraliaSouthEast", "protocols" : ["TCP"] }, { "destination_addresses" : ["MicrosoftDefenderForEndpoint"], "destination_ports" : ["443"], "name" : "MicrosoftDefenderForEndpoint", "protocols" : ["TCP"] }, { "destination_addresses" : ["OneDSCollector"], "destination_ports" : ["443"], "name" : "OneDSCollector", "protocols" : ["TCP"] }]
}

variable "firewall_dnat_rules" {
  description = "Platform DNAT firewall rules. Applied via DnatRuleCollectionGroup (P:100). Each rule translates a public IP:port to an internal destination."
  type = list(object({
    name                = string
    protocols           = list(string)
    source_addresses    = optional(list(string), ["*"])
    destination_address = string
    destination_ports   = list(string)
    translated_address  = string
    translated_port     = string
  }))
  default = []
}

variable "firewall_idps_mode" {
  description = "Azure Firewall IDPS mode for child policy."
  type        = string
  default     = "Alert and Deny"

  validation {
    condition     = contains(["Alert", "Deny", "Off"], var.firewall_idps_mode)
    error_message = "variable value does not match the validator"
  }
}

variable "firewall_sku_tier" {
  description = "Azure Firewall SKU tier"
  type        = string
  default     = "Premium"

  validation {
    condition     = contains(["Basic", "Standard", "Premium"], var.firewall_sku_tier)
    error_message = "variable value does not match the validator"
  }
}

variable "firewall_subnet_route_table_id" {
  description = "Route table ID to associate with AzureFirewallSubnet. Set to null to disable."
  type        = string
  default     = null
}

variable "firewall_threat_intel_mode" {
  description = "Firewall Threat Intelligence mode"
  type        = string
  default     = "Alert and Deny"

  validation {
    condition     = contains(["Alert", "Deny", "Off", "Alert and Deny"], var.firewall_threat_intel_mode)
    error_message = "variable value does not match the validator"
  }
}

variable "firewall_zones" {
  description = "Availability zones for Firewall"
  type        = list(string)
  default     = ["1", "2", "3"]
}

variable "flow_logs_enable_traffic_analytics" {
  description = "Enable Traffic Analytics for VNet flow logs."
  type        = bool
  default     = true
}

variable "flow_logs_location_code" {
  description = "Location code segment for flow logs storage account name"
  type        = string
  default     = "aea"

  validation {
    condition     = can(regex("^[a-z]{1,5}$", var.flow_logs_location_code))
    error_message = "variable value does not match the validator"
  }
}

variable "flow_logs_retention_days" {
  description = "Number of days to retain VNet flow log data."
  type        = number
  default     = 90
}

variable "flow_logs_storage_account_name" {
  description = "Name of the storage account for VNet flow logs."
  type        = string
  default     = ""
}

variable "flow_logs_storage_account_rg" {
  description = "Resource group of the storage account for VNet flow logs."
  type        = string
  default     = "isvpaea1rgmanagement01"
}

variable "flow_logs_tier" {
  description = "Tier segment for flow logs storage account name"
  type        = string
  default     = "1"

  validation {
    condition     = can(regex("^[a-z0-9]{1,5}$", var.flow_logs_tier))
    error_message = "variable value does not match the validator"
  }
}

variable "fw_platform_source_addresses" {
  description = "Source address ranges for platform-level firewall rules (Windows Update, Backup, Defender, etc.). Covers both East and Southeast supernets."
  type        = list(string)
  default     = ["172.18.128.0/19", "172.18.160.0/19"]
}

variable "global_tags" {
  description = "Tags applied to ALL resources"
  type        = map(string)
  default = {
    Application        = "Landing Zone"
    Company            = "ASDistribution"
    CostCenter         = "IT-PLATFORM-001"
    Criticality        = "Critical"
    DataClassification = "Internal"
    Department         = "IT Infrastructure"
    Environment        = "prod"
    ManagedBy          = "Terraform"
    Owner              = "platform-team@asdistribution.com.au"
    Project            = "Azure-Landing-Zone"
  }
}

variable "governance_tags" {
  type    = map(string)
  default = {}
}

variable "hub_gateway_routes" {
  description = "Routes for the hub GatewaySubnet route table."
  type = map(object({
    address_prefix = string
    next_hop_type  = optional(string, "VirtualAppliance")
  }))
  default = {}
}

variable "hub_subnets_aue" {
  description = "Subnet configuration for Hub Australia East"
  type        = map(string)
  default = {
    appgateway_expansion_subnet   = "10.247.249.192/26"
    appgateway_subnet             = "10.247.248.192/27"
    bastion_subnet                = "10.247.248.64/26"
    dns_resolver_inbound_subnet   = "10.247.249.96/27"
    dns_resolver_outbound_subnet  = "10.247.249.128/27"
    firewall_management_subnet    = "10.247.248.224/27"
    firewall_subnet               = "10.247.248.128/26"
    gateway_subnet                = "10.247.248.0/26"
    platform_management_subnet    = "10.247.249.160/27"
    private_link_endpoints_subnet = "10.247.249.32/26"
    route_server_subnet           = "10.247.249.0/27"
  }
}

variable "hub_subnets_ause" {
  description = "Subnet configuration for Hub Australia Southeast"
  type        = map(string)
  default = {
    bastion_subnet               = "172.18.160.64/26"
    dns_resolver_inbound_subnet  = "172.18.161.96/27"
    dns_resolver_outbound_subnet = "172.18.161.128/27"
    firewall_management_subnet   = "172.18.160.224/27"
    firewall_subnet              = "172.18.160.128/26"
    gateway_subnet               = "172.18.160.0/26"
    management_subnet            = "172.18.161.160/27"
    private_endpoints_subnet     = "172.18.161.32/27"
  }
}

variable "hub_vnet_address_space_aue" {
  description = "Address space for Hub VNet Australia East"
  type        = list(string)
  default     = ["172.18.128.0/23"]
}

variable "hub_vnet_address_space_ause" {
  description = "Address space for Hub VNet Australia Southeast"
  type        = list(string)
  default     = ["172.18.160.0/23"]
}

variable "identity_tags" {
  description = "Tags for Identity layer resources"
  type        = map(string)
  default     = {}
}

variable "include_azure_security_benchmark" {
  type    = bool
  default = true
}

variable "include_iso27001_initiative" {
  type    = bool
  default = false
}

variable "include_nist_initiative" {
  type    = bool
  default = false
}

variable "include_vm_insights" {
  type    = bool
  default = true
}

variable "instance" {
  description = "Instance number for F02 naming convention (e.g., '001', '002')."
  type        = string
  default     = "001"

  validation {
    condition     = can(regex("^[0-9]{3}$", var.instance))
    error_message = "variable value does not match the validator"
  }
}

variable "invoice_section_name" {
  description = "Invoice section name for MCA"
  type        = string
  default     = ""
}

variable "l01_default_tags" {
  description = "Default tags for subscriptions."
  type        = map(string)
  default = {
    ManagedBy = "Terraform"
    Module    = "L01-subscription-vending"
  }
}

variable "landing_zone_tags" {
  description = "Tags for Landing Zone resources (workloads)"
  type        = map(string)
  default     = {}
}

variable "law_total_retention_days" {
  description = "Total retention (interactive + archive) in days enforced on LAW tables by policy."
  type        = number
  default     = 401
}

variable "lighthouse_authorizations" {
  description = "Permanent RBAC authorizations for the MSP."
  type = list(object({
    principal_id           = string
    role_definition_id     = string
    principal_display_name = string
  }))
  default = [{ "principal_display_name" : "re_csp_exp_mgd_cld_reader_aad", "principal_id" : "422f0e03-3bbb-47ac-8873-1a8f5c3445f2", "role_definition_id" : "acdd72a7-3385-48ef-bd42-f606fba81ae7" }, { "principal_display_name" : "re_csp_exp_mgd_cld_lawreader_aad", "principal_id" : "b75f5ed3-e175-4014-bfd6-019eeb80e62f", "role_definition_id" : "73c42c96-874c-492b-b04d-ab87d138a893" }, { "principal_display_name" : "re_csp_exp_mgd_cld_billingreader_aad", "principal_id" : "27a43f53-1b62-4489-afe3-3d037e1215f2", "role_definition_id" : "fa23ad8b-c56e-40d8-ac0c-ce449e1d2c64" }, { "principal_display_name" : "re_csp_exp_mgd_cld_sentinelresponder_aad", "principal_id" : "a2d10230-eaea-4c4f-89ca-eece550e7f2c", "role_definition_id" : "3e150937-b8fe-4cfb-8069-0eaf05ecd056" }]
}

variable "lighthouse_eligible_authorizations" {
  description = "Eligible (JIT) RBAC authorizations for the MSP with MFA."
  type = list(object({
    principal_id                = string
    role_definition_id          = string
    principal_display_name      = string
    multi_factor_auth_provider  = optional(string, "Azure")
    maximum_activation_duration = optional(string, "PT4H")
    approvers = optional(list(object({
      principal_id           = string
      principal_display_name = optional(string, null)
    })), [])
  }))
  default = [{ "approvers" : [], "maximum_activation_duration" : "PT4H", "multi_factor_auth_provider" : "Azure", "principal_display_name" : "re_csp_exp_mgd_cld_contributor_aad", "principal_id" : "dbe57856-d2f2-4376-83e9-8b652c4a8c09", "role_definition_id" : "b24988ac-6180-42a0-ab88-20f7382dd24c" }, { "approvers" : [], "maximum_activation_duration" : "PT4H", "multi_factor_auth_provider" : "Azure", "principal_display_name" : "re_csp_exp_mgd_cld_vmcontributor_aad", "principal_id" : "bd1a4c6f-88cf-4d25-ada3-433fb1264a98", "role_definition_id" : "9980e02c-c2be-4d73-94e8-173b1dc7cf3c" }, { "approvers" : [], "maximum_activation_duration" : "PT4H", "multi_factor_auth_provider" : "Azure", "principal_display_name" : "re_csp_exp_mgd_cld_webcontributor_aad", "principal_id" : "9a16d86c-c461-464c-869a-707b4e515988", "role_definition_id" : "de139f84-1756-47ae-9be6-808fbbe84772" }, { "approvers" : [], "maximum_activation_duration" : "PT4H", "multi_factor_auth_provider" : "Azure", "principal_display_name" : "re_csp_exp_mgd_cld_networkcontributor_aad", "principal_id" : "dd0b8f34-938d-4f8c-b0d5-259220cc2bb1", "role_definition_id" : "4d97b98b-1d4f-4787-a291-c67834d212e7" }, { "approvers" : [], "maximum_activation_duration" : "PT4H", "multi_factor_auth_provider" : "Azure", "principal_display_name" : "re_csp_exp_mgd_cld_storagecontributor_aad", "principal_id" : "a369d2e0-15b5-4992-a48f-87857bc64e96", "role_definition_id" : "17d1049b-9a84-46fb-8f53-869881c3d3ab" }, { "approvers" : [], "maximum_activation_duration" : "PT4H", "multi_factor_auth_provider" : "Azure", "principal_display_name" : "re_csp_exp_mgd_cld_policycontributor_aad", "principal_id" : "d1d89d0b-b526-4601-bf2a-33bfd139ffa9", "role_definition_id" : "fb1c8493-542b-48eb-b624-b4c8fea62acd" }, { "approvers" : [], "maximum_activation_duration" : "PT4H", "multi_factor_auth_provider" : "Azure", "principal_display_name" : "re_csp_exp_mgd_cld_securityreader_aad", "principal_id" : "d1504eda-53b6-41ec-901f-e62fdc5375ab", "role_definition_id" : "39bc4728-0917-49c7-9d2c-d95423bc2eb4" }]
}

variable "lighthouse_managing_tenant_id" {
  description = "Tenant ID of the managing MSP (Experteq)."
  type        = string
  default     = "5939f07c-33b9-44b2-88ca-a7e5dca85c23"
}

variable "lighthouse_msp_offer_description" {
  description = "Description of the Lighthouse managed service offer."
  type        = string
  default     = "Experteq VDC Managed Service- Azure Compliance Offering - Lighthouse"
}

variable "lighthouse_msp_offer_name" {
  description = "Display name of the Lighthouse managed service offer."
  type        = string
  default     = "Experteq VDC Managed Service"
}

variable "local_network_gateway" {
  description = "Peer IP address of the on-premises VPN device used by the NGBL1 local network gateway"
  type        = string
  default     = "203.15.142.69"
}

variable "log_analytics_custom_name" {
  description = "Custom name for Log Analytics (overrides F02 naming)."
  type        = string
  default     = null
}

variable "log_analytics_retention_days" {
  description = "Interactive retention days for Log Analytics."
  type        = number
  default     = 90
}

variable "log_analytics_sku" {
  description = "SKU for Log Analytics Workspace."
  type        = string
  default     = "PerGB2018"
}

variable "log_analytics_total_retention_days" {
  description = "Total retention days (interactive + archive)."
  type        = number
  default     = 401
}

variable "log_analytics_workspace_id" {
  description = "Log Analytics Workspace ID (optional, will be created by M01 later)."
  type        = string
  default     = ""
}

variable "log_retention_days" {
  type    = number
  default = 90
}

variable "maintenance_configurations" {
  description = "Maintenance configurations for Update Management."
  type        = any
  default     = {}
}

variable "management_group_assignments" {
  type    = map(any)
  default = {}
}

variable "management_group_exemptions" {
  type    = map(any)
  default = {}
}

variable "management_group_id" {
  type    = string
  default = "f99285bf-47be-4ab5-960b-9d39f69284ee"
}

variable "management_group_name" {
  type    = string
  default = "Tenant Root Group"
}

variable "management_instance" {
  description = "Instance number for Management resources."
  type        = string
  default     = "01"
}

variable "management_project" {
  description = "Project name for Management F03 tags."
  type        = string
  default     = "ISV-Azure-Landing-Zone"
}

variable "management_project_name" {
  description = "Project name for Management resources naming."
  type        = string
  default     = "platform"
}

variable "management_tags" {
  description = "Tags for Management layer resources"
  type        = map(string)
  default = {

  }
}

variable "max_waiver_duration_days" {
  type    = number
  default = 365
}

variable "monitor_diagnostic_resource_types" {
  description = "Azure resource types whose diagnostic logs are routed to LAW Monitoring (operational)."
  type        = list(string)
  default = [
    "microsoft.recoveryservices/vaults",
    "microsoft.network/virtualnetworks",
    "microsoft.network/loadbalancers",
    "microsoft.network/applicationgateways"
  ]
}

variable "owner" {
  description = "Owner email address for F03 tags (required)."
  type        = string
  default     = "devsecops@experteq.com"

  validation {
    condition     = can(regex("^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\\.[a-zA-Z]{2,}$", var.owner))
    error_message = "variable value does not match the validator"
  }
}

variable "project" {
  description = "Project name for F03 tags."
  type        = string
  default     = "Azure-Landing-Zone"
}

variable "project_name" {
  description = "Project name for resource naming (e.g., 'platform', 'lz')."
  type        = string
  default     = "platform"

  validation {
    condition     = can(regex("^[a-z0-9]+(-[a-z0-9]+)*$", var.project_name)) && length(var.project_name) >= 2
    error_message = "variable value does not match the validator"
  }
}

variable "require_expiration_for_waivers" {
  type    = bool
  default = true
}

variable "required_tags" {
  type    = list(string)
  default = ["Environment", "Owner", "CostCenter", "Application", "Criticality"]
}

variable "resource_exemptions" {
  type    = map(any)
  default = {}
}

variable "resource_group_assignments" {
  type    = map(any)
  default = {}
}

variable "resource_group_exemptions" {
  type    = map(any)
  default = {}
}

variable "resource_group_name_dns_aue" {
  description = "DNS Resource Group name for Australia East"
  type        = string
  default     = "rg-connectivity-dns-aue-001"
}

variable "resource_group_name_dns_ause" {
  description = "DNS Resource Group name for Australia Southeast"
  type        = string
  default     = "rg-connectivity-dns-ause-001"
}

variable "resource_group_name_network_aue" {
  description = "Network Resource Group name for Australia East"
  type        = string
  default     = "rg-connectivity-network-aue-001"
}

variable "resource_group_name_network_ause" {
  description = "Network Resource Group name for Australia Southeast"
  type        = string
  default     = "rg-connectivity-network-ause-001"
}

variable "resource_health_alert_config" {
  description = "Resource Health alert configuration."
  type = object({
    enabled         = bool
    name            = string
    description     = string
    current_states  = list(string)
    previous_states = list(string)
    reason_types    = list(string)
    severity        = string
  })
  default = {
    enabled         = true
    name            = "ISV Resource Health Alert"
    description     = "Alerts when resources become degraded"
    current_states  = ["Degraded", "Unavailable"]
    previous_states = ["Available"]
    reason_types    = ["PlatformInitiated", "Unknown", "UserInitiated"]
    severity        = "warning"
  }
}

variable "role_definition_ids" {
  type    = map(list(string))
  default = {}
}

variable "root_id" {
  description = "ID/Name for the root management group. Used in resource naming (e.g., 'intelly')."
  type        = string
  default     = "xyz"

  validation {
    condition     = can(regex("^[a-zA-Z0-9-_]+$", var.root_id)) && length(var.root_id) >= 2 && length(var.root_id) <= 90
    error_message = "variable value does not match the validator"
  }
}

variable "root_name" {
  description = "Display name for the root management group (e.g., 'Intelly Group')."
  type        = string
  default     = "xyz"

  validation {
    condition     = length(var.root_name) >= 2 && length(var.root_name) <= 90
    error_message = "variable value does not match the validator"
  }
}

variable "root_parent_id" {
  description = "The ID of the Tenant Root Group. Use your Azure AD Tenant ID."
  type        = string
  default     = "/providers/Microsoft.Management/managementGroups/f99285bf-47be-4ab5-960b-9d39f69284ee"

  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", var.root_parent_id))
    error_message = "variable value does not match the validator"
  }
}

variable "sandbox_exempted_policy_assignments" {
  description = "List of policy assignment keys to exempt in sandbox."
  type        = list(string)
  default     = []
}

variable "secondary_location" {
  description = "Secondary Azure region for DR."
  type        = string
  default     = "australiasoutheast"
}

variable "security_tags" {
  description = "Tags for Security layer resources"
  type        = map(string)
  default     = {}
}

variable "sentinel_data_connectors" {
  description = "Sentinel data connectors to enable. WARNING: Some require specific licenses (Azure AD P1/P2, M365 E5, etc.)"
  type = object({
    azure_active_directory           = optional(bool, false)
    azure_activity                   = optional(bool, true)
    defender_for_cloud               = optional(bool, true)
    threat_intelligence              = optional(bool, true)
    microsoft_cloud_app_security     = optional(bool, false)
    office_365                       = optional(bool, false)
    microsoft_365_defender           = optional(bool, false)
    azure_advanced_threat_protection = optional(bool, false)
    microsoft_business_applications  = optional(bool, false)
    windows_security_events          = optional(bool, false)
    syslog_via_ama                   = optional(bool, false)
    entra_id_protection              = optional(bool, false)
    azure_sql_database               = optional(bool, false)
    misp2sentinel                    = optional(bool, false)
    windows_server_dns               = optional(bool, false)
    network_security_groups          = optional(bool, false)
    cloudflare                       = optional(bool, false)
  })
  default = {
    azure_active_directory           = false
    azure_activity                   = true
    defender_for_cloud               = true
    threat_intelligence              = false
    microsoft_cloud_app_security     = false
    office_365                       = false
    microsoft_365_defender           = false
    azure_advanced_threat_protection = false
    microsoft_business_applications  = false
    windows_security_events          = false
    syslog_via_ama                   = false
    entra_id_protection              = false
    azure_sql_database               = false
    misp2sentinel                    = false
    windows_server_dns               = false
    network_security_groups          = false
    cloudflare                       = false
  }
}

variable "sentinel_diagnostic_resource_types" {
  description = "Azure resource types whose diagnostic logs are routed to LAW Sentinel (security)."
  type        = list(string)
  default = [
    "microsoft.keyvault/vaults",
    "microsoft.network/publicipaddresses",
    "microsoft.network/networksecuritygroups"
  ]
}

variable "sentinel_enable_ueba" {
  description = "Enable User and Entity Behavior Analytics (UEBA)."
  type        = bool
  default     = false
}

variable "sentinel_ueba_data_sources" {
  description = "Data sources for UEBA."
  type        = list(string)
  default     = ["AuditLogs", "AzureActivity", "SigninLogs"]
}

variable "sentinel_watchlists" {
  description = "Watchlists to create in Sentinel."
  type = map(object({
    display_name    = string
    description     = optional(string, "")
    item_search_key = string
    source          = optional(string, "Local")
    labels          = optional(list(string), [])
  }))
  default = null
}

variable "service_health_alert_config" {
  description = "Service Health alert configuration."
  type = object({
    enabled     = bool
    name        = string
    description = string
    event_types = list(string)
    regions     = list(string)
    services    = list(string)
    severity    = string
  })
  default = {
    enabled     = true
    name        = "ISV Service Health Alert"
    description = "Alerts for Azure service health incidents"
    event_types = ["Incident", "Maintenance", "Security", "Informational"]
    regions     = ["Australia East", "Australia Southeast", "Global"]
    services    = []
    severity    = "critical"
  }
}

variable "severity_action_group_mapping" {
  description = "Mapping of severity to action group keys."
  type        = map(string)
  default = {
    critical = "critical"
    info     = "info"
    warning  = "warning"
  }
}

variable "spoke_subscription_ids" {
  description = <<EOT
Map of spoke environment key → Azure subscription ID.
    Keys must match the spokes variable and provider aliases.
    Example: { dev = "xxxx", test = "yyyy", prod = "zzzz" }
EOT
  type        = map(string)
  default = {
    dev = "451e4258-070d-4f43-b087-a5d933c439c2"
  }
}

variable "spoke_workload" {
  description = "Default workload short name for all spokes (e.g. 'app', 'web')."
  type        = string
  default     = "app"
}

variable "spokes" {
  description = <<EOT
 Map of spoke environments to deploy. Each key is a short identifier
    (e.g. "dev", "test", "prod") and the value contains the spoke configuration.
EOT
  type = map(object({
    environment   = string       # Development, Test, Staging, Production
    instance      = string       # "01", "02", etc.
    address_space = list(string) # VNet CIDR(s)
    subnets = map(object({
      address_prefixes                              = list(string)
      custom_name                                   = optional(string, null)
      private_link_service_network_policies_enabled = optional(bool, true)
      private_endpoint_network_policies             = optional(string, "Enabled")
      service_endpoints                             = optional(list(string), [])
      delegation = optional(object({
        name = string
        service_delegation = object({
          name    = string
          actions = optional(list(string), [])
        })
      }), null)
    }))
    # Peering
    allow_gateway_transit = optional(bool, true)
    use_remote_gateways   = optional(bool, true)
    # Route table
    udr_subnet_keys               = optional(list(string), ["aks", "jmp"])
    disable_bgp_route_propagation = optional(bool, true)
    additional_routes = optional(map(object({
      address_prefix         = string
      next_hop_type          = string
      next_hop_in_ip_address = optional(string, null)
    })), {})
    # NSG rules
    nsg_rules = optional(map(object({
      nsg_key                      = string
      priority                     = number
      direction                    = string
      access                       = string
      protocol                     = string
      source_port_range            = optional(string, "*")
      source_port_ranges           = optional(list(string), null)
      destination_port_range       = optional(string, null)
      destination_port_ranges      = optional(list(string), null)
      source_address_prefix        = optional(string, null)
      source_address_prefixes      = optional(list(string), null)
      destination_address_prefix   = optional(string, null)
      destination_address_prefixes = optional(list(string), null)
    })), {})
    # Bastion
    bastion_target_subnet_keys = optional(list(string), ["aks", "jmp"])
    # Private DNS zone links
    private_dns_zone_links = optional(map(object({
      zone_name           = string
      resource_group_name = string
    })), {})
    # Monitoring & lock
    enable_vnet_diagnostics = optional(bool, true)
    enable_nsg_diagnostics  = optional(bool, true)
    enable_delete_lock      = optional(bool, true)
    # Deploy flag
    enabled = optional(bool, true)
    # Tags override (merged with common tags)
    extra_tags = optional(map(string), {})
    # Naming overrides (brownfield only)
    custom_vnet_name                 = optional(string, null)
    custom_resource_group_name       = optional(string, null)
    custom_route_table_name          = optional(string, null)
    custom_default_route_name        = optional(string, null)
    custom_peering_name_spoke_to_hub = optional(string, null)
    custom_peering_name_hub_to_spoke = optional(string, null)
    custom_nsg_names                 = optional(map(string), {})
    additional_vnets = optional(map(object({
      address_space               = list(string)
      allow_gateway_transit       = optional(bool, false)
      use_remote_gateways         = optional(bool, true)
      hub_allow_forwarded_traffic = optional(bool, true)
      subnets = optional(map(object({
        address_prefixes                  = list(string)
        private_endpoint_network_policies = optional(string, "Enabled")
      })), {})
    })), {})
  }))
  default = {
    dev = {
      additional_routes = {}
      additional_vnets = {
        cin = {
          address_space               = ["172.18.136.0/22"]
          allow_gateway_transit       = true
          hub_allow_forwarded_traffic = true
          subnets = {
            pep = {
              address_prefixes                  = ["172.18.136.0/22"]
              private_endpoint_network_policies = "Disabled"
            }
          }
          use_remote_gateways = true
        }
      }
      address_space              = ["172.18.132.0/24"]
      allow_gateway_transit      = true
      bastion_target_subnet_keys = ["aks", "jmp"]
      custom_default_route_name  = null
      custom_nsg_names = {
        jmp = "isvnaea1subcclnjmp01"
      }
      custom_peering_name_hub_to_spoke = null
      custom_peering_name_spoke_to_hub = null
      custom_resource_group_name       = null
      custom_route_table_name          = null
      custom_vnet_name                 = null
      disable_bgp_route_propagation    = true
      enable_delete_lock               = true
      enable_nsg_diagnostics           = false
      enable_vnet_diagnostics          = false
      enabled                          = true
      environment                      = "Development"
      extra_tags                       = {}
      instance                         = "01"
      nsg_rules = {
        AKS_Internet_OutBound = {
          access                       = "Allow"
          destination_address_prefix   = "Internet"
          destination_address_prefixes = null
          destination_port_range       = "*"
          destination_port_ranges      = null
          direction                    = "Outbound"
          nsg_key                      = "aks"
          priority                     = 2000
          protocol                     = "*"
          source_address_prefix        = "172.18.132.0/27"
          source_address_prefixes      = null
          source_port_range            = "*"
          source_port_ranges           = null
        }
        Allow-Intra-Subnet_Inbound = {
          access                       = "Allow"
          destination_address_prefix   = "172.18.132.0/27"
          destination_address_prefixes = null
          destination_port_range       = "*"
          destination_port_ranges      = null
          direction                    = "Inbound"
          nsg_key                      = "aks"
          priority                     = 2000
          protocol                     = "*"
          source_address_prefix        = "172.18.132.0/27"
          source_address_prefixes      = null
          source_port_range            = "*"
          source_port_ranges           = null
        }
        Allow-Intra-Subnet_Outbound = {
          access                       = "Allow"
          destination_address_prefix   = "172.18.132.0/27"
          destination_address_prefixes = null
          destination_port_range       = "*"
          destination_port_ranges      = null
          direction                    = "Outbound"
          nsg_key                      = "aks"
          priority                     = 2001
          protocol                     = "*"
          source_address_prefix        = "172.18.132.0/27"
          source_address_prefixes      = null
          source_port_range            = "*"
          source_port_ranges           = null
        }
        AllowAksToCINPEPSub_Outbound = {
          access                       = "Allow"
          destination_address_prefix   = "172.18.136.0/22"
          destination_address_prefixes = null
          destination_port_range       = "*"
          destination_port_ranges      = null
          direction                    = "Outbound"
          nsg_key                      = "aks"
          priority                     = 2003
          protocol                     = "*"
          source_address_prefix        = "172.18.132.0/27"
          source_address_prefixes      = null
          source_port_range            = "*"
          source_port_ranges           = null
        }
        AllowAksToPEPSub_Inbound = {
          access                       = "Allow"
          destination_address_prefix   = "172.18.132.64/26"
          destination_address_prefixes = null
          destination_port_range       = "*"
          destination_port_ranges      = null
          direction                    = "Inbound"
          nsg_key                      = "pep"
          priority                     = 2000
          protocol                     = "*"
          source_address_prefix        = "172.18.132.0/27"
          source_address_prefixes      = null
          source_port_range            = "*"
          source_port_ranges           = null
        }
        AllowAksToPEPSub_Outbound = {
          access                       = "Allow"
          destination_address_prefix   = "172.18.132.64/26"
          destination_address_prefixes = null
          destination_port_range       = "*"
          destination_port_ranges      = null
          direction                    = "Outbound"
          nsg_key                      = "aks"
          priority                     = 2002
          protocol                     = "*"
          source_address_prefix        = "172.18.132.0/27"
          source_address_prefixes      = null
          source_port_range            = "*"
          source_port_ranges           = null
        }
        AllowJumpSubToVNet_Outbound = {
          access                       = "Allow"
          destination_address_prefix   = "VirtualNetwork"
          destination_address_prefixes = null
          destination_port_range       = "*"
          destination_port_ranges      = null
          direction                    = "Outbound"
          nsg_key                      = "jmp"
          priority                     = 2001
          protocol                     = "*"
          source_address_prefix        = "172.18.132.32/27"
          source_address_prefixes      = null
          source_port_range            = "*"
          source_port_ranges           = null
        }
        AllowPEPSubToVNet_Outbound = {
          access                       = "Allow"
          destination_address_prefix   = "VirtualNetwork"
          destination_address_prefixes = null
          destination_port_range       = "*"
          destination_port_ranges      = null
          direction                    = "Outbound"
          nsg_key                      = "pep"
          priority                     = 2000
          protocol                     = "*"
          source_address_prefix        = "172.18.132.64/26"
          source_address_prefixes      = null
          source_port_range            = "*"
          source_port_ranges           = null
        }
        Allow_Outbound_to_AzureCloud_Jump = {
          access                       = "Allow"
          destination_address_prefix   = "Internet"
          destination_address_prefixes = null
          destination_port_range       = null
          destination_port_ranges      = ["443", "80", "1688"]
          direction                    = "Outbound"
          nsg_key                      = "jmp"
          priority                     = 990
          protocol                     = "Tcp"
          source_address_prefix        = "VirtualNetwork"
          source_address_prefixes      = null
          source_port_range            = "*"
          source_port_ranges           = null
        }
        Allow_Outbound_to_AzureCloud_PEP = {
          access                       = "Allow"
          destination_address_prefix   = "Internet"
          destination_address_prefixes = null
          destination_port_range       = null
          destination_port_ranges      = ["443", "80", "1688"]
          direction                    = "Outbound"
          nsg_key                      = "pep"
          priority                     = 990
          protocol                     = "Tcp"
          source_address_prefix        = "VirtualNetwork"
          source_address_prefixes      = null
          source_port_range            = "*"
          source_port_ranges           = null
        }
        Jump_Internet_OutBound = {
          access                       = "Allow"
          destination_address_prefix   = "Internet"
          destination_address_prefixes = null
          destination_port_range       = "*"
          destination_port_ranges      = null
          direction                    = "Outbound"
          nsg_key                      = "jmp"
          priority                     = 2000
          protocol                     = "*"
          source_address_prefix        = "172.18.132.32/27"
          source_address_prefixes      = null
          source_port_range            = "*"
          source_port_ranges           = null
        }
      }
      private_dns_zone_links = {}
      subnets = {
        aks = {
          address_prefixes                              = ["172.18.132.0/27"]
          custom_name                                   = null
          delegation                                    = null
          private_endpoint_network_policies             = "Enabled"
          private_link_service_network_policies_enabled = true
          service_endpoints                             = []
        }
        jmp = {
          address_prefixes                              = ["172.18.132.32/27"]
          custom_name                                   = null
          delegation                                    = null
          private_endpoint_network_policies             = "Enabled"
          private_link_service_network_policies_enabled = true
          service_endpoints                             = []
        }
        pep = {
          address_prefixes                              = ["172.18.132.64/26"]
          custom_name                                   = null
          delegation                                    = null
          private_endpoint_network_policies             = "Disabled"
          private_link_service_network_policies_enabled = true
          service_endpoints                             = []
        }
        pls = {
          address_prefixes                              = ["172.18.132.128/25"]
          custom_name                                   = null
          delegation                                    = null
          private_endpoint_network_policies             = "Enabled"
          private_link_service_network_policies_enabled = false
          service_endpoints                             = []
        }
      }
      udr_subnet_keys     = ["aks", "jmp"]
      use_remote_gateways = true
    }
    prod = {
      additional_routes = {}
      additional_vnets = {
        cin = {
          address_space               = ["172.18.144.0/22"]
          allow_gateway_transit       = true
          hub_allow_forwarded_traffic = true
          subnets = {
            pep = {
              address_prefixes                  = ["172.18.144.0/22"]
              private_endpoint_network_policies = "Disabled"
            }
          }
          use_remote_gateways = false
        }
      }
      address_space              = ["172.18.140.0/24"]
      allow_gateway_transit      = false
      bastion_target_subnet_keys = ["aks", "jmp"]
      custom_default_route_name  = null
      custom_nsg_names = {
        jmp = "isvpaea1nsgcntjmp01"
      }
      custom_peering_name_hub_to_spoke = null
      custom_peering_name_spoke_to_hub = null
      custom_resource_group_name       = null
      custom_route_table_name          = null
      custom_vnet_name                 = null
      disable_bgp_route_propagation    = true
      enable_delete_lock               = true
      enable_nsg_diagnostics           = false
      enable_vnet_diagnostics          = false
      enabled                          = true
      environment                      = "Production"
      extra_tags                       = {}
      instance                         = "01"
      nsg_rules = {
        AKS_Internet_OutBound = {
          access                       = "Allow"
          destination_address_prefix   = "Internet"
          destination_address_prefixes = null
          destination_port_range       = "*"
          destination_port_ranges      = null
          direction                    = "Outbound"
          nsg_key                      = "aks"
          priority                     = 2000
          protocol                     = "*"
          source_address_prefix        = "172.18.140.0/27"
          source_address_prefixes      = null
          source_port_range            = "*"
          source_port_ranges           = null
        }
        Allow-Intra-Subnet_Inbound = {
          access                       = "Allow"
          destination_address_prefix   = "172.18.140.0/27"
          destination_address_prefixes = null
          destination_port_range       = "*"
          destination_port_ranges      = null
          direction                    = "Inbound"
          nsg_key                      = "aks"
          priority                     = 2000
          protocol                     = "*"
          source_address_prefix        = "172.18.140.0/27"
          source_address_prefixes      = null
          source_port_range            = "*"
          source_port_ranges           = null
        }
        Allow-Intra-Subnet_Outbound = {
          access                       = "Allow"
          destination_address_prefix   = "172.18.140.0/27"
          destination_address_prefixes = null
          destination_port_range       = "*"
          destination_port_ranges      = null
          direction                    = "Outbound"
          nsg_key                      = "aks"
          priority                     = 2001
          protocol                     = "*"
          source_address_prefix        = "172.18.140.0/27"
          source_address_prefixes      = null
          source_port_range            = "*"
          source_port_ranges           = null
        }
        AllowAksToCINPEPSub_Outbound = {
          access                       = "Allow"
          destination_address_prefix   = "172.18.144.0/22"
          destination_address_prefixes = null
          destination_port_range       = "*"
          destination_port_ranges      = null
          direction                    = "Outbound"
          nsg_key                      = "aks"
          priority                     = 2003
          protocol                     = "*"
          source_address_prefix        = "172.18.140.0/27"
          source_address_prefixes      = null
          source_port_range            = "*"
          source_port_ranges           = null
        }
        AllowAksToPEPSub_Inbound = {
          access                       = "Allow"
          destination_address_prefix   = "172.18.140.64/26"
          destination_address_prefixes = null
          destination_port_range       = "*"
          destination_port_ranges      = null
          direction                    = "Inbound"
          nsg_key                      = "pep"
          priority                     = 2000
          protocol                     = "*"
          source_address_prefix        = "172.18.140.0/27"
          source_address_prefixes      = null
          source_port_range            = "*"
          source_port_ranges           = null
        }
        AllowAksToPEPSub_Outbound = {
          access                       = "Allow"
          destination_address_prefix   = "172.18.140.64/26"
          destination_address_prefixes = null
          destination_port_range       = "*"
          destination_port_ranges      = null
          direction                    = "Outbound"
          nsg_key                      = "aks"
          priority                     = 2002
          protocol                     = "*"
          source_address_prefix        = "172.18.140.0/27"
          source_address_prefixes      = null
          source_port_range            = "*"
          source_port_ranges           = null
        }
        AllowJumpSubToVNet_Outbound = {
          access                       = "Allow"
          destination_address_prefix   = "VirtualNetwork"
          destination_address_prefixes = null
          destination_port_range       = "*"
          destination_port_ranges      = null
          direction                    = "Outbound"
          nsg_key                      = "jmp"
          priority                     = 2001
          protocol                     = "*"
          source_address_prefix        = "172.18.140.32/27"
          source_address_prefixes      = null
          source_port_range            = "*"
          source_port_ranges           = null
        }
        AllowPEPSubToVNet_Outbound = {
          access                       = "Allow"
          destination_address_prefix   = "VirtualNetwork"
          destination_address_prefixes = null
          destination_port_range       = "*"
          destination_port_ranges      = null
          direction                    = "Outbound"
          nsg_key                      = "pep"
          priority                     = 2000
          protocol                     = "*"
          source_address_prefix        = "172.18.140.64/26"
          source_address_prefixes      = null
          source_port_range            = "*"
          source_port_ranges           = null
        }
        Allow_Outbound_to_AzureCloud_Jump = {
          access                       = "Allow"
          destination_address_prefix   = "Internet"
          destination_address_prefixes = null
          destination_port_range       = null
          destination_port_ranges      = ["443", "80", "1688"]
          direction                    = "Outbound"
          nsg_key                      = "jmp"
          priority                     = 990
          protocol                     = "Tcp"
          source_address_prefix        = "VirtualNetwork"
          source_address_prefixes      = null
          source_port_range            = "*"
          source_port_ranges           = null
        }
        Allow_Outbound_to_AzureCloud_PEP = {
          access                       = "Allow"
          destination_address_prefix   = "Internet"
          destination_address_prefixes = null
          destination_port_range       = null
          destination_port_ranges      = ["443", "80", "1688"]
          direction                    = "Outbound"
          nsg_key                      = "pep"
          priority                     = 990
          protocol                     = "Tcp"
          source_address_prefix        = "VirtualNetwork"
          source_address_prefixes      = null
          source_port_range            = "*"
          source_port_ranges           = null
        }
        Jump_Internet_OutBound = {
          access                       = "Allow"
          destination_address_prefix   = "Internet"
          destination_address_prefixes = null
          destination_port_range       = "*"
          destination_port_ranges      = null
          direction                    = "Outbound"
          nsg_key                      = "jmp"
          priority                     = 2000
          protocol                     = "*"
          source_address_prefix        = "172.18.140.32/27"
          source_address_prefixes      = null
          source_port_range            = "*"
          source_port_ranges           = null
        }
      }
      private_dns_zone_links = {}
      subnets = {
        aks = {
          address_prefixes                              = ["172.18.140.0/27"]
          custom_name                                   = null
          delegation                                    = null
          private_endpoint_network_policies             = "Enabled"
          private_link_service_network_policies_enabled = true
          service_endpoints                             = []
        }
        jmp = {
          address_prefixes                              = ["172.18.140.32/27"]
          custom_name                                   = null
          delegation                                    = null
          private_endpoint_network_policies             = "Enabled"
          private_link_service_network_policies_enabled = true
          service_endpoints                             = []
        }
        pep = {
          address_prefixes                              = ["172.18.140.64/26"]
          custom_name                                   = null
          delegation                                    = null
          private_endpoint_network_policies             = "Disabled"
          private_link_service_network_policies_enabled = true
          service_endpoints                             = []
        }
        pls = {
          address_prefixes                              = ["172.18.140.128/25"]
          custom_name                                   = null
          delegation                                    = null
          private_endpoint_network_policies             = "Enabled"
          private_link_service_network_policies_enabled = false
          service_endpoints                             = []
        }
      }
      udr_subnet_keys     = ["aks", "jmp"]
      use_remote_gateways = false
    }
  }
}

variable "subscription_assignments" {
  type    = map(any)
  default = {}
}

variable "subscription_exemptions" {
  type    = map(any)
  default = {}
}

variable "subscription_ids_by_mg" {
  description = "Map of management group names to subscription IDs for initial placement."
  type        = map(list(string))
  default     = {}
}

variable "subscriptions" {
  description = "Subscriptions to create."
  type = map(object({
    display_name    = string
    archetype       = string
    workload_type   = optional(string, "Production")
    owner_object_id = optional(string, null)
    tags            = optional(map(string), {})
    budget = optional(object({
      amount = number
      notifications = optional(map(object({
        threshold      = number
        contact_emails = optional(list(string), [])
      })), {})
    }), null)
  }))
  default = {}
}

variable "tags" {
  description = "Additional tags to apply to resources."
  type        = map(string)
  default = {
    ManagedBy = "Terraform"
  }
}

variable "tfstate_location_code" {
  description = "Location code segment for tfstate storage account name"
  type        = string
  default     = "aea"

  validation {
    condition     = can(regex("^[a-z]{1,5}$", var.tfstate_location_code))
    error_message = "variable value does not match the validator"
  }
}

variable "tfstate_storage_account_name" {
  description = "Name of the Terraform state storage account (from Excel plan)."
  type        = string
  default     = ""
}

variable "tfstate_tier" {
  description = "Tier segment for tfstate storage account name"
  type        = string
  default     = "2"

  validation {
    condition     = can(regex("^[a-z0-9]{1,5}$", var.tfstate_tier))
    error_message = "variable value does not match the validator"
  }
}

variable "timeouts" {
  description = "Timeout configuration for management group operations."
  type        = any
  default     = { "create" : "30m", "delete" : "30m", "read" : "5m", "update" : "30m" }
}

variable "update_management_custom_name_prefix" {
  description = "Custom name prefix for update management."
  type        = string
  default     = null
}

variable "update_target_locations" {
  description = "Target locations for update management."
  type        = list(string)
  default     = ["australiaeast", "australiasoutheast"]
}

variable "vm_assignments" {
  description = "VM assignments for maintenance configurations."
  type        = any
  default     = {}
}

variable "vpn_connections" {
  description = "VPN Site-to-Site connections configuration"
  type = map(object({
    name                = string
    gateway_address     = string
    address_space       = list(string)
    shared_key          = string
    bgp_enabled         = optional(bool, false)
    bgp_asn             = optional(number, null)
    bgp_peering_address = optional(string, null)
    ipsec_policy = optional(object({
      dh_group         = string
      ike_encryption   = string
      ike_integrity    = string
      ipsec_encryption = string
      ipsec_integrity  = string
      pfs_group        = string
    }), null)
  }))
  default = {}
}

variable "vpn_gateway_sku" {
  description = "VPN Gateway SKU"
  type        = string
  default     = "VpnGw1AZ"

  validation {
    condition     = contains(["VpnGw1", "VpnGw2", "VpnGw3", "VpnGw1AZ", "VpnGw2AZ", "VpnGw3AZ"], var.vpn_gateway_sku)
    error_message = "variable value does not match the validator"
  }
}

variable "vpn_ngbl1_address_prefixes" {
  description = "Address prefixes for Azure local network gateway"
  type        = list(string)
  default     = ["172.18.16.0/25", "10.254.150.0/24"]

  validation {
    condition     = length(var.vpn_ngbl1_address_prefixes) > 0
    error_message = "variable value does not match the validator"
  }
}

variable "vpn_ngbl1_shared_key" {
  description = "Shared key for NGBL1 IPsec VPN connection"
  type        = string
  sensitive   = true
}

variable "waf_mode" {
  description = "WAF mode: Detection or Prevention"
  type        = string
  default     = "Prevention"

  validation {
    condition     = contains(["Detection", "Prevention"], var.waf_mode)
    error_message = "variable value does not match the validator"
  }
}

variable "waf_rule_set_version" {
  description = "OWASP rule set version for WAF"
  type        = string
  default     = "3.2"
}

variable "wait_for_subscription_creation" {
  type    = string
  default = "60s"
}

