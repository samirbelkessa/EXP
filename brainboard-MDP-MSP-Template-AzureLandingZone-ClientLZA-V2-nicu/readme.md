# Azure Landing Zone -- Full Orchestrator

## Overview

This orchestrator deploys a complete **Azure Landing Zone** following Microsoft's Cloud Adoption Framework (CAF) enterprise-scale design. It uses a **hub-spoke topology** with centralized connectivity, governance, management, and security layers -- all managed from a single Terraform/OpenTofu state.

**Deployment is done in 2 steps:**

1. **Platform Baseline** (`deploy_spokes = false`) -- Management Groups, Policies, Hub VNet, Firewall, Bastion, DNS, Sentinel, Defender
2. **Client Spokes** (`deploy_spokes = true`) -- Spoke VNets, NSGs, peerings, firewall rules, route tables, diagnostics

**Runtime:** [Brainboard](https://www.brainboard.co/) (OpenTofu >= 1.11.4)
**Modules sourced via:** `git::https://github.com/samirbelkessa/Landing-Zone//Terraform-Azure-LZ/modules/...?ref=main`
**AVM modules:** `Azure/avm-ptn-alz-connectivity-hub-and-spoke-vnet/azurerm` (v0.14.7), `Azure/avm-res-network-applicationgateway/azurerm` (v0.4.3)

---

## Step 1: Prerequisites

### Tools

| Tool | Version | Notes |
|------|---------|-------|
| Terraform | >= 1.5.0 | or OpenTofu >= 1.11.4 (Brainboard runtime) |
| AzureRM provider | >= 3.80.0 | |
| AzAPI provider | >= 2.8.0 | For Sentinel data connectors |
| Azure CLI (`az`) | Latest | For verification and troubleshooting |
| Git | Latest | Module sources use `git::https://` |

### Azure Subscriptions (6 required)

| Subscription | Purpose | Variable key |
|-------------|---------|-------------|
| **Management** | Log Analytics, Automation, Diagnostics, Update Management | `existing_subscriptions["management"]` |
| **Connectivity** | Hub VNet, Firewall, Bastion, DNS, Application Gateway | `existing_subscriptions["connectivity"]` |
| **Identity** | Identity services, monitoring | `existing_subscriptions["identity"]` |
| **Security** | Sentinel LAW, Defender, DCR | `existing_subscriptions["security"]` |
| **Client Dev** | Spoke VNet for development workloads | `spoke_subscription_ids["dev"]` |
| **Client Prod** | Spoke VNet for production workloads | `spoke_subscription_ids["prod"]` |

### Permissions

- **Owner** on all 6 subscriptions (required for RBAC assignments, policy assignments, resource provider registration)
- **Management Group Contributor** on the tenant root group (for creating the MG hierarchy)
- **Resource Policy Contributor** at root MG scope (auto-assigned to Brainboard SPN during deploy)

### Brainboard SPN

- Object ID configured via `brainboard_spn_object_id`
- The orchestrator auto-creates role assignments for this SPN:
  - `Resource Policy Contributor` at root MG scope
  - `Microsoft Sentinel Contributor` on the Sentinel LAW

---

## Step 2: Configuration

### 2.1 -- Subscription IDs (single source of truth)

All subscription references are centralized in **two variables only**. Providers, Lighthouse delegations, Defender remediation scopes, and Sentinel connectors are all derived automatically.

**Platform subscriptions** -- `existing_subscriptions`:

```hcl
existing_subscriptions = {
  "connectivity" = {
    subscription_id = "<CONNECTIVITY-SUB-ID>"
    archetype       = "connectivity"
  }
  "management" = {
    subscription_id = "<MANAGEMENT-SUB-ID>"
    archetype       = "management"
  }
  "security" = {
    subscription_id = "<SECURITY-SUB-ID>"
    archetype       = "management"       # placed under Management MG
  }
  "identity" = {
    subscription_id = "<IDENTITY-SUB-ID>"
    archetype       = "identity"
  }
}
```

**Spoke subscriptions** -- `spoke_subscription_ids`:

```hcl
spoke_subscription_ids = {
  dev  = "<CLIENT-DEV-SUB-ID>"
  prod = "<CLIENT-PROD-SUB-ID>"
}
```

> **Important:** Do NOT add client subscriptions to `existing_subscriptions`. They are auto-merged via `local.all_existing_subscriptions` in `locals.tf`.

### 2.2 -- Key variables in terraform.tfvars

#### Identity & Naming

| Variable | Description | Example |
|----------|-------------|---------|
| `root_id` | Short ID for root MG, used in all resource naming (F02) | `"isv"` |
| `root_name` | Display name of root management group | `"ISV Group"` |
| `root_parent_id` | Azure AD Tenant ID (parent of root MG) | `"f99285bf-..."` |

#### Regions

| Variable | Description | Default |
|----------|-------------|---------|
| `default_location` | Primary Azure region | `"australiaeast"` |
| `secondary_location` | DR region (used when `enable_secondary_region = true`) | `"australiasoutheast"` |

#### Tags

| Variable | Description | Example |
|----------|-------------|---------|
| `cost_center` | Cost center code (3-20 chars) | `"ISV"` |
| `management_project_name` | Workload name for management resources | `"platform"` |
| `owner` | Owner email for F03 tags | `"devsecops@company.com"` |
| `environment` | Environment code | `"prod"` |
| `global_tags` | Tags applied to ALL resources (map) | See `terraform.tfvars` |

#### Networking

| Variable | Description | Default |
|----------|-------------|---------|
| `hub_vnet_address_space_aue` | Hub VNet CIDR (primary) | `["172.18.128.0/23"]` |
| `hub_vnet_address_space_ause` | Hub VNet CIDR (DR) | `["172.18.160.0/23"]` |
| `hub_subnets_aue` | Subnet CIDRs for hub east (gateway, bastion, firewall, DNS, etc.) | See defaults |
| `hub_subnets_ause` | Subnet CIDRs for hub southeast | See defaults |
| `spokes` | Map of spoke configurations (VNet CIDR, subnets, NSG rules, peering) | See `terraform.tfvars` |
| `fw_platform_source_addresses` | Source CIDRs for platform firewall rules | `["172.18.128.0/19", "172.18.160.0/19"]` |

#### Optional Features

| Variable | Description | Default |
|----------|-------------|---------|
| `deploy_bastion` | Deploy Azure Bastion in hub | `true` |
| `enable_vpn_gateway` | Deploy VPN Gateway in hub | `false` |
| `enable_expressroute_gateway` | Deploy ExpressRoute Gateway | `false` |
| `enable_application_gateway` | Deploy Application Gateway (WAF_v2) | `false` |
| `enable_secondary_region` | Deploy DR infrastructure in secondary region | `false` |
| `enable_ddos_protection` | Enable DDoS Protection Plan (skip if using Cloudflare) | `false` |
| `enable_lighthouse` | Enable Azure Lighthouse MSP delegation | `false` |

### 2.3 -- Providers (no modification needed)

The `providers.tf` file automatically derives all provider configurations from the two subscription ID variables:

- **Platform providers** (`azurerm.management`, `azurerm.connectivity`, `azurerm.identity`, `azurerm.security`) read from `var.existing_subscriptions`
- **Spoke providers** (`azurerm.client_dev`, `azurerm.client_prod`) read from `var.spoke_subscription_ids`
- Spoke providers include `resource_provider_registrations = "none"` to avoid conflicts with existing registrations
- **AzAPI providers** target management and security subscriptions

To add a new spoke environment (e.g. `staging`):
1. Add the subscription ID to `spoke_subscription_ids`
2. Add a new provider block in `providers.tf` with alias `client_staging`
3. Add the spoke config to `var.spokes`
4. Add a new `module "client_client_staging"` block in `main.tf`

---

## Step 3: Deploy Platform (Baseline ALZ)

### 3.1 -- Set deploy_spokes to false

In `terraform.tfvars`:

```hcl
deploy_spokes = false
```

### 3.2 -- Deploy via Brainboard

1. In your Brainboard variable set, ensure `deploy_spokes = false`
2. Trigger a **Plan** from the Brainboard UI
3. Review the plan output, then trigger **Apply**

### 3.3 -- What gets created

| Layer | Resources |
|-------|-----------|
| **Foundations (F01)** | Management Group hierarchy (root, platform, landing-zones, sandbox, decommissioned, corp/online prod/nonprod) |
| **Governance (G01-G04)** | Custom policy definitions, initiatives, assignments, exemptions |
| **Management (M01-M08)** | Log Analytics (Sentinel + Monitor), Automation Account, Action Groups, Alerts, Update Management, DCR, Diagnostics Storage |
| **Connectivity** | Hub VNet (AUE), Azure Firewall (Premium), Bastion (Standard), Private DNS zones + resolver, Firewall policies (global + regional child) |
| **Security (S02)** | Sentinel onboarding, data connectors (Azure Activity, Defender for Cloud) |
| **Subscription Vending (L01)** | Resource group creation, subscription placement into MGs |
| **Other** | Terraform state storage account, RBAC assignments, Lighthouse delegations |

### 3.4 -- time_sleep resources during platform deploy

| Resource | Duration | Purpose |
|----------|----------|---------|
| `wait_for_rbac_propagation` | 120s | Brainboard SPN policy contributor role propagation |
| `wait_for_policy_rbac` | 120s | Policy RBAC propagation before G01 |
| `wait_for_mg_rbac` | 60s | MG + policy def propagation before G03 |
| `wait_for_global_policy` | 30s | Global firewall policy before child policies |
| `wait_for_child_policies` | 30s | Child firewall policies before AVM connectivity |
| `wait_for_security_rg` | 60s | Security RG creation before Sentinel |
| `wait_for_sentinel_rbac` | 120s | Sentinel contributor role before Entra ID connector |
| `wait_for_firewall` | 60s | Firewall creation before baseline rules |

### 3.5 -- Estimated duration

~30-45 minutes (includes ~8 minutes of `time_sleep` waits)

### 3.6 -- Verification

Check these outputs in the Brainboard apply log:

- `connectivity_deployment_status`
- `management_deployment_status`
- `all_mg_ids`
- `root_mg_id`

---

## Step 4: Deploy Spokes (Client Landing Zones)

### 4.1 -- Set deploy_spokes to true

In `terraform.tfvars`:

```hcl
deploy_spokes = true
```

### 4.2 -- Deploy via Brainboard

1. In your Brainboard variable set, change `deploy_spokes = true`
2. Trigger a **Plan** from the Brainboard UI
3. Review the plan output, then trigger **Apply**

### 4.3 -- What gets created

| Component | Details |
|-----------|---------|
| **ClientLZ Dev** (`module.client_client_dev`) | Spoke VNet, subnets (aks, jmp, pep, pls), NSGs, route table, hub peering, firewall app+network rules, additional VNets |
| **ClientLZ Prod** (`module.client_client_prod`) | Same structure as Dev in production subscription |
| **Firewall rules** | Per-client application rules (AKS, CluedIn registry, Helm, licensing), network rules (Jump-to-AKS) |
| **Peerings** | Spoke-to-hub and hub-to-spoke peering per environment |
| **Private DNS links** | Spoke VNets linked to hub private DNS zones |
| **Diagnostics** | VNet flow logs, NSG diagnostics (when enabled) |
| **Managed Identity** | User-assigned managed identity for Dev spoke |
| **Policy remediations** | Defender and diagnostic settings remediations across all subscriptions |

### 4.4 -- time_sleep during spoke deploy

| Resource | Duration | Purpose |
|----------|----------|---------|
| `wait_for_mg_subscription_placement` | 300s | Waits for MG policy propagation to spoke subscriptions before remediation tasks |

### 4.5 -- Estimated duration

~20-30 minutes (includes 5 minutes for `wait_for_mg_subscription_placement`)

### 4.6 -- Verification

Check these outputs in the Brainboard apply log:

- `spoke_vnet_ids`
- `spoke_subnet_ids`
- `spoke_nsg_ids`
- `spoke_resource_group_names`
- `spoke_computed_names`

---

## Step 5: Post-deployment Verification

### Portal Checklist

- [ ] Management Groups visible under tenant root with correct hierarchy
- [ ] Policy definitions and initiatives visible at root MG scope
- [ ] Policy assignments active on correct MG scopes
- [ ] Hub VNet exists in connectivity subscription with all subnets
- [ ] Azure Firewall running with Premium tier, global + child policies
- [ ] Bastion Host reachable in hub VNet
- [ ] Private DNS zones created and linked to hub VNet
- [ ] Sentinel workspace active with data connectors (Azure Activity, Defender)
- [ ] Defender for Cloud plans enabled on all subscriptions
- [ ] Spoke VNets peered to hub with traffic flowing through firewall
- [ ] NSGs associated with spoke subnets
- [ ] Route tables forcing spoke traffic through firewall

### Key Outputs (visible in Brainboard apply log)

**Platform:**
- `connectivity_deployment_status` -- hub/firewall/bastion/VPN/DNS status per component
- `management_deployment_status` -- LAW/automation/alerts/DCR status
- `management_layer_config` -- resource names and IDs for management resources

**Networking:**
- `connectivity_firewall_private_ip_addresses` -- Firewall private IPs per region
- `connectivity_firewall_public_ip_addresses` -- Firewall public IPs per region
- `connectivity_virtual_network_resource_ids` -- Hub VNet IDs per region
- `connectivity_dns_server_private_ip_addresses` -- DNS resolver IPs

**Security:**
- `s02_sentinel_onboarding_id` -- Sentinel onboarding resource ID
- `s02_sentinel_enabled_connectors` -- List of active data connectors

**Spokes:**
- `spoke_vnet_ids` -- Spoke VNet resource IDs
- `spoke_subnet_ids` -- Subnet IDs per spoke

---

## Step 6: Troubleshooting

### InvalidCreateRemediationRequest -- policy assignment out of scope

**Error:**
```
Error: creating Subscription Policy Remediation: unexpected status 404
InvalidCreateRemediationRequest: The specified policy assignment ... is out of scope
```

**Cause:** Azure Policy propagation from Management Group to subscriptions is not yet complete. This typically happens on the first apply when MG hierarchy and policy assignments are brand new.

**Solution:** Re-run the apply in Brainboard. By the second run, Azure has finished propagating the policy assignments. The `time_sleep.wait_for_mg_subscription_placement` (300s) mitigates this for spoke remediations, but platform subscription remediations may still hit this on first deploy.

---

### RoleAssignmentExists (409 Conflict)

**Error:**
```
Error: authorization.RoleAssignmentsClient#Create: StatusCode=409
RoleAssignmentExists: The role assignment already exists.
```

**Cause:** The role assignment exists in Azure (created in a previous partial apply) but is not tracked in the Terraform state.

**Solution:**
1. Find the existing role assignment ID in Azure Portal or via `az role assignment list`
2. In Brainboard, use the **Import** feature or run via the CLI tab:
   ```
   tofu import 'azurerm_role_assignment.brainboard_policy_contributor' "<full-role-assignment-id>"
   ```

---


### Firewall Policy lock / ParentPolicyInUse

**Error:**
```
Error: deleting/updating Firewall Policy: policy is in use by a child policy
```

**Cause:** The global firewall policy cannot be modified while child policies reference it. The `time_sleep` resources handle ordering, but manual re-applies can hit race conditions.

**Solution:** Re-run the apply in Brainboard. The dependency chain ensures correct ordering:
```
firewall_global_policy -> wait_for_global_policy -> firewall_child_policy_aue/ause -> wait_for_child_policies -> alz_connectivity
```

---

### Sentinel data connector requires license

**Error:**
```
Error: creating Sentinel data connector: license not found
```

**Cause:** Some Sentinel data connectors require specific licenses (Azure AD P1/P2, M365 E5, etc.)

**Solution:** In `terraform.tfvars`, only enable connectors matching your license:
```hcl
sentinel_data_connectors = {
  azure_activity      = true   # Always available
  defender_for_cloud  = true   # Always available with Defender
  office_365          = false  # Requires M365 license
  # ...
}
```

---

### Conditional Deployment Flags

#### deploy_* flags (deploy/skip entire modules)

| Flag | Default | Description |
|------|---------|-------------|
| `deploy_spokes` | `true` | **Master switch** for spoke/client landing zones. Set `false` for Step 3 (platform only). |
| `deploy_connectivity` | `true` | Hub VNet, Firewall, Bastion, DNS, firewall policies |
| `deploy_bastion` | `true` | Azure Bastion Host in hub |
| `deploy_m01_log_analytics` | `true` | Sentinel Log Analytics Workspace (security sub) |
| `deploy_m01_log_analytics_monitor` | `true` | Monitoring Log Analytics Workspace (management sub) |
| `deploy_m02_automation` | `true` | Automation Account |
| `deploy_m03_action_groups` | `true` | Monitor Action Groups (Critical/Warning/Info) |
| `deploy_m04_alerts` | `true` | Service Health, Resource Health, Activity Log alerts |
| `deploy_m06_update_management` | `true` | Update Management maintenance configurations |
| `deploy_m07_dcr` | `true` | Data Collection Rules (Windows/Linux perf, security events) |
| `deploy_m08_diagnostics_storage` | `false` | Diagnostics storage account (AUE) |
| `deploy_m08_diagnostics_storage_ase` | `false` | Diagnostics storage account (AUSE, requires `enable_secondary_region`) |
| `deploy_s02_sentinel` | `true` | Microsoft Sentinel onboarding + data connectors |
| `deploy_policy_assignments` | `true` | G03 policy assignments (CAF, Defender, deny, etc.) |
| `deploy_exemptions` | `false` | G04 policy exemptions |
| `deploy_defender_for_cloud` | `true` | Defender for Cloud plans via DeployIfNotExists |
| `deploy_defender_remediation` | `true` | Post-deploy Defender remediation tasks |
| `deploy_tfstate_storage` | `true` | Terraform state storage account in management sub |
| `deploy_spoke_vnet_flow_logs` | `true` | VNet flow logs on spoke VNets |
| `deploy_hub_vnet_flow_log` | `true` | VNet flow log on hub VNet |
| `deploy_firewall_dnat_rules` | `false` | DNAT rules on global firewall policy |

#### enable_* flags (feature toggles)

| Flag | Default | Description |
|------|---------|-------------|
| `enable_secondary_region` | `false` | Deploy DR infra in Australia Southeast |
| `enable_vpn_gateway` | `false` | VPN Gateway in hub (enables gateway transit on peerings) |
| `enable_expressroute_gateway` | `false` | ExpressRoute Gateway in hub |
| `enable_application_gateway` | `false` | Application Gateway (WAF_v2) in hub |
| `enable_ddos_protection` | `false` | DDoS Protection Plan (skip if using Cloudflare) |
| `enable_lighthouse` | `true` | Azure Lighthouse MSP delegation |
| `enable_remediation` | `true` | Post-deploy policy remediation (diag settings + Defender) |
| `enable_diagnostic_settings` | `true` | Diagnostic settings on management resources |
| `enable_subscription_diagnostics` | `true` | Activity Log diagnostic settings on all subscriptions |
| `enable_waf` | `true` | WAF on Application Gateway (requires `enable_application_gateway`) |
| `enable_log_analytics_dr` | `false` | Cross-region LAW for DR |
| `enable_la_linked_storage` | `false` | Link storage account to LAW (Custom Logs, Query, Alerts) |

---

## Architecture Reference

```
Tenant Root Group
 └── <root_name> (root MG)
      ├── Platform
      │    ├── Management        ← management sub
      │    ├── Connectivity      ← connectivity sub
      │    │    └── Hub VNet (AUE)
      │    │         ├── GatewaySubnet
      │    │         ├── AzureBastionSubnet
      │    │         ├── AzureFirewallSubnet
      │    │         ├── DNS_Resolvers_inbound
      │    │         ├── DNS_Resolvers_outbound
      │    │         └── ApplicationGatewaySubnet (optional)
      │    ├── Identity          ← identity sub
      │    └── Security          ← security sub (Sentinel LAW)
      ├── Landing Zones
      │    ├── Corp
      │    │    ├── Corp-Prod
      │    │    └── Corp-NonProd
      │    ├── Online
      │    │    ├── Online-Prod  ← client-prod sub
      │    │    └── Online-NonProd ← client-dev sub
      │    └── Sandbox
      └── Decommissioned
```

### Module Dependency Chain

```
management_groups
  ├── brainboard_policy_contributor ─── wait_for_policy_rbac (120s)
  │                                          └── policy_definitions
  │                                                └── policy_set_definitions
  │                                                      └── policy_assignments ─── wait_for_mg_rbac (60s)
  │                                                            └── policy_exemptions
  ├── l01-subscription-vending-v2
  │     ├── m01_log_analytics (security sub)
  │     │     ├── m02_automation_account
  │     │     ├── m03_action_groups ── m04_monitor_alerts
  │     │     ├── m07_data_collection_rules
  │     │     └── s02_sentinel ── wait_for_security_rg (60s)
  │     ├── m08_diagnostics_storage
  │     ├── firewall_global_policy ── wait_for_global_policy (30s)
  │     │     ├── firewall_child_policy_aue
  │     │     └── firewall_child_policy_ause
  │     │           └── wait_for_child_policies (30s)
  │     │                 └── alz_connectivity (AVM hub-spoke)
  │     │                       ├── application_gateway (optional)
  │     │                       ├── bastion_nsg_aue
  │     │                       ├── private_dns_zone_fabric
  │     │                       └── firewall_baseline_rules ── wait_for_firewall (60s)
  │     └── m01_log_analytics_monitor (management sub)
  └── [deploy_spokes = true]
        ├── client_client_dev ── wait_for_mg_subscription_placement (300s)
        └── client_client_prod    └── defender_remediation (batched b1→b5)
```

---

## Step 7: Full Destroy Procedure

A full destroy requires **manual pre-steps** before running the Brainboard destroy, because several Azure resources have protections that block automated deletion.

### 7.1 -- Remove LAW archive table from state

The `azurerm_log_analytics_workspace_table.archive` resource cannot be destroyed via Terraform (Azure does not support deleting LAW tables). It must be removed from the state **before** running destroy.

1. In Brainboard, go to **Settings > State Management**
2. Find and remove the following resource:
   ```
   module.m01_log_analytics[0].azurerm_log_analytics_workspace_table.archive
   ```
3. Click **Remove from state** (this does NOT delete the table in Azure -- it only untracks it)

> **Why:** If this resource stays in state, the destroy will fail with a `DeletionNotSupported` error on the LAW table.

### 7.2 -- Delete resource locks in Azure Portal

Terraform cannot destroy resources protected by `CanNotDelete` management locks. Remove them manually before the destroy.

Go to **Azure Portal > Resource > Locks** and delete the locks on:

| Resource | Subscription | Lock type |
|----------|-------------|-----------|
| Spoke VNet Dev | Client Dev | CanNotDelete |
| Spoke VNet Prod | Client Prod | CanNotDelete |
| Sentinel Log Analytics Workspace | Security | CanNotDelete |

> **Tip:** Search for "Locks" in each resource's left menu, or use:
> ```bash
> az lock list --resource-group <rg-name> --output table
> az lock delete --name <lock-name> --resource-group <rg-name>
> ```

### 7.3 -- Remove Sentinel legacy solutions

Sentinel installs legacy solutions (`Updates` and `ChangeTracking`) that are linked to the Log Analytics Workspace. These block the LAW deletion if not removed first.

1. In **Azure Portal**, go to the **Sentinel Log Analytics Workspace** (security subscription)
2. Navigate to **Classic > Legacy solutions** (or **Settings > Solutions** in the LAW blade)
3. Delete the following solutions:
   - `Updates(<workspace-name>)`
   - `ChangeTracking(<workspace-name>)`

> **Why:** These legacy solutions create hidden dependencies. If left in place, the LAW destroy will hang or fail with a `ConflictError`.

### 7.4 -- Run destroy from Brainboard

Once the 3 pre-steps are completed:

1. In Brainboard, trigger a **Destroy** from the UI
2. Review the destroy plan, then confirm

### 7.5 -- Re-run destroy if needed

The first destroy may fail partially (dependency ordering, eventual consistency, API timeouts). This is **expected behavior**.

1. Check the error in the Brainboard destroy log
2. **Re-trigger a Destroy** from the Brainboard UI without any manual intervention
3. The second pass will clean up the remaining resources that failed on the first attempt

> **Note:** It may take up to **2-3 destroy runs** to fully clean the environment. Each pass removes more resources as dependencies are resolved.

### Estimated duration

~20-30 minutes (first destroy) + ~5-10 minutes per additional pass if needed

### Troubleshooting destroy failures

| Error | Cause | Fix |
|-------|-------|-----|
| `DeletionNotSupported` on LAW table | Step 7.1 was skipped | Remove the resource from state, re-run destroy |
| `ScopeLocked` / `CanNotDelete` | Step 7.2 was skipped | Delete the lock in Portal, re-run destroy |
| `ConflictError` on LAW deletion | Step 7.3 was skipped | Remove legacy solutions from LAW, re-run destroy |
| `AuthorizationFailed` | SPN lost permissions (MG deleted before role assignments) | Re-run destroy -- second pass cleans up remaining resources |
| 204 on `SecurityInsights` | Sentinel onboarding already removed | Benign error, ignore |

# How to Customize the Landing Zone Template

This document describes the standard procedures for customizing the Landing Zone:
1. **Adding a feature toggle** — introduce a variable to enable/disable a feature
2. **Adding firewall or NSG rules** — add security rules without modifying code

## Overview

The Landing Zone uses boolean variables (`enable_*` / `deploy_*`) to let each client activate or deactivate features without modifying the codebase. All toggles follow the same 4-file pattern:

```
variables.tf  -->  Declare the variable (type, default, description)
locals.tf     -->  Conditionalize dependent resources (subnets, locals)
main.tf       -->  Reference var.xxx instead of hardcoded true/false
readme.md     -->  Document the variable in the feature table
```

## Step-by-Step Procedure

### Step 1 - Identify the scope of the feature

Before writing any code, map out everything the feature controls:

| Question | Example (DNS Resolver) |
|----------|----------------------|
| Which resources are created? | `azurerm_private_dns_resolver`, inbound/outbound endpoints |
| Which subnets are required? | `DNS_Resolvers_inbound`, `DNS_Resolvers_outbound` |
| Are there dependent locals? | `connectivity_dns_forwarding_rules` |
| Which `enabled_resources` flags? | `private_dns_resolver` in AUE + AUSE hubs |
| Are there cross-dependencies? | Outbound endpoint depends on `dns_forward_zones` |

### Step 2 - Declare the variable in `variables.tf`

Add the variable next to related `enable_*` variables for readability.

```hcl
variable "enable_dns_resolver" {
  description = "Deploy Azure Private DNS Resolver in hub virtual networks"
  type        = bool
  default     = true
}
```

**Conventions:**
- Prefix: `enable_` for features, `deploy_` for full resource groups/stacks
- Type: always `bool`
- Default: `true` if the feature is standard for most clients, `false` if optional
- Description: one sentence explaining what the toggle controls

### Step 3 - Conditionalize subnets in `locals.tf`

If the feature requires dedicated subnets, move them from the "always-on" block to a conditional block using the existing ternary pattern:

**Before (always-on):**
```hcl
connectivity_custom_subnets_aue = merge(
  # ...
  {
    snet-hub-appgw = { ... }
    dns_resolver = { ... }           # <-- always created
    DNS_Resolvers_outbound = { ... } # <-- always created
  },
  # ...
)
```

**After (conditional):**
```hcl
connectivity_custom_subnets_aue = merge(
  # ...
  {
    snet-hub-appgw = { ... }
  },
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
  # ...
)
```

**Pattern:** `var.enable_xxx ? { resource_definitions } : {}`

This pattern is already used for:
- `var.deploy_bastion` --> Bastion subnet
- `var.enable_appgw_expansion_subnet` --> AppGateway expansion subnet
- `var.enable_fw_management_subnet` --> Firewall management subnet
- `var.enable_route_server_subnet` --> Route server subnet
- `var.enable_private_link_endpoints_subnet` --> Private link endpoints subnet
- `var.enable_platform_management_subnet` --> Platform management subnet

### Step 4 - Update `enabled_resources` and module calls in `main.tf`

Replace hardcoded `true`/`false` values with the variable reference:

```hcl
# Before
enabled_resources = {
  private_dns_resolver = true
}

# After
enabled_resources = {
  private_dns_resolver = var.enable_dns_resolver
}
```

If the feature spans multiple regions (AUE + AUSE), update both blocks.

If the feature is a module call with `count`, use the same pattern:
```hcl
count = var.deploy_xxx ? 1 : 0
```

### Step 5 - Document in `readme.md`

Add the variable to the feature toggles table in the readme:

```markdown
| `enable_dns_resolver` | `true` | Deploy Azure Private DNS Resolver in hub VNets |
```

## Quick Reference - Existing Toggles

| Variable | Default | Controls |
|----------|---------|----------|
| `deploy_bastion` | `false` | Bastion host + subnet |
| `deploy_spokes` | `true` | All spoke deployments |
| `enable_vpn_gateway` | `false` | VPN Gateway + gateway transit on peerings |
| `enable_expressroute_gateway` | `false` | ExpressRoute Gateway |
| `enable_dns_resolver` | `true` | Private DNS Resolver + subnets |
| `enable_resource_provider_registration` | `false` | Resource provider registration on spokes |
| `enable_fw_management_subnet` | `false` | Firewall management subnet |
| `enable_route_server_subnet` | `false` | Route server subnet |
| `enable_appgw_expansion_subnet` | `false` | AppGateway expansion subnet |
| `enable_private_link_endpoints_subnet` | `false` | Private link endpoints subnet |
| `enable_platform_management_subnet` | `false` | Platform management subnet |
| `enable_waf` | `true` | Web Application Firewall |
| `enable_secondary_region` | `true` | Secondary region (AUSE) deployment |

## Checklist - Feature Toggle

- [ ] Variable declared in `variables.tf` with description and default
- [ ] Subnets conditionalized in `locals.tf` (if applicable)
- [ ] `enabled_resources` / `count` updated in `main.tf`
- [ ] All regions updated (AUE + AUSE if applicable)
- [ ] `readme.md` updated
- [ ] Plan with feature ON = no diff vs current
- [ ] Plan with feature OFF = resources removed

---

# How to Add Firewall or NSG Rules

Adding security rules requires **no code changes**. All rules are defined in `terraform.tfvars` and applied via `terraform apply`.

## NSG Rules

NSG rules are applied at two levels:

### Base rules (applied to ALL spokes)

Variable: `base_nsg_rules`

These rules are inherited by every NSG in every spoke. Use for organization-wide standards (e.g., allow Azure Load Balancer, deny all outbound).

```hcl
base_nsg_rules = {
  # Existing rules...

  # Add a new rule:
  "My_New_Global_Rule" = {
    priority                   = 1020
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    source_address_prefix      = "10.0.0.0/8"
    destination_address_prefix = "VirtualNetwork"
    destination_port_ranges    = ["443"]
  }
}
```

### Per-spoke rules (specific to a spoke/subnet)

Variable: `spokes["dev"].nsg_rules` or `spokes["prod"].nsg_rules`

These rules target a specific NSG via `nsg_key` (matching a subnet key like `aks`, `pep`, `app`, etc.).

```hcl
spokes = {
  dev = {
    # ...
    nsg_rules = {
      # Existing rules...

      # Add a new rule:
      "Allow_MyApp_Inbound" = {
        nsg_key                    = "aks"           # target NSG (matches subnet key)
        priority                   = 2010
        direction                  = "Inbound"
        access                     = "Allow"
        protocol                   = "Tcp"
        source_port_range          = "*"
        source_address_prefix      = "10.0.0.0/8"
        destination_address_prefix = "172.18.132.0/27"
        destination_port_ranges    = ["443", "8080"]
      }
    }
  }
}
```

## Firewall Rules

Firewall rules are defined at multiple levels:

### Baseline rules (applied globally to all traffic)

| Variable | Type | Scope |
|----------|------|-------|
| `firewall_baseline_network_rules` | L4 network rules | All clients |
| `firewall_baseline_application_rules` | L7 application rules | All clients |
| `firewall_dnat_rules` | DNAT rules | All clients |

### Client-specific rules

| Variable | Type | Scope |
|----------|------|-------|
| `client_firewall_app_rules["cln"]` | L7 application rules | Per client |
| `client_firewall_net_rules["cln"]["dev"]` | L4 network rules | Per client + environment |

### Example - Add a client application rule

```hcl
client_firewall_app_rules = {
  "cln" = [
    # Existing rules...

    # Add a new rule:
    { name              = "Allow_MyNewService_Outbound"
      source_addresses  = ["172.18.132.0/27"]
      destination_fqdns = ["myservice.example.com", "api.example.com"]
      protocols         = [{ type = "Https", port = 443 }]
    },
  ]
}
```

### Example - Add a client network rule

```hcl
client_firewall_net_rules = {
  "cln" = {
    "dev" = [
      # Existing rules...

      # Add a new rule:
      { name                  = "Allow_DB_Access"
        source_subnet_key     = "aks"
        destination_subnet_key = "pep"
        destination_ports     = ["1433"]
        protocols             = ["TCP"]
      },
    ]
  }
}
```

## Summary

| What | Where | Code change needed? |
|------|-------|-------------------|
| Global NSG rule | `base_nsg_rules` in `terraform.tfvars` | No |
| Per-spoke NSG rule | `spokes["env"].nsg_rules` in `terraform.tfvars` | No |
| Global firewall rule | `firewall_baseline_*` in `terraform.tfvars` | No |
| Client firewall app rule | `client_firewall_app_rules` in `terraform.tfvars` | No |
| Client firewall net rule | `client_firewall_net_rules` in `terraform.tfvars` | No |
| DNAT rule | `firewall_dnat_rules` in `terraform.tfvars` | No |

After adding rules, run `terraform apply` to push the changes.

