# S02 — Sentinel

## Overview

Onboards Microsoft Sentinel (SIEM/SOAR) onto a Log Analytics Workspace and configures data connectors for Microsoft security services. Supports 8 native connectors, the Cloudflare CCF connector (Logpush → Blob Storage), multi-subscription Defender for Cloud connector, watchlists, and UEBA.

**Module path:** `modules/Security/S02-sentinel/`

## Data Connectors

| Connector | Resource Type | Prerequisites |
|-----------|---------------|---------------|
| **Entra ID** | `azurerm_sentinel_data_connector_azure_active_directory` | Entra ID P1/P2 |
| **Defender for Cloud** | `azurerm_sentinel_data_connector_azure_security_center` | Per-subscription (for_each) |
| **Threat Intelligence** | `azurerm_sentinel_data_connector_threat_intelligence` | — |
| **MCAS** | `azurerm_sentinel_data_connector_microsoft_cloud_app_security` | Alerts + discovery logs |
| **Office 365** | `azurerm_sentinel_data_connector_office_365` | Exchange + SharePoint + Teams |
| **M365 Defender** | `azurerm_sentinel_data_connector_microsoft_defender_advanced_threat_protection` | E5 licence |
| **Defender for Identity** | `azurerm_sentinel_data_connector_azure_advanced_threat_protection` | — |
| **Dynamics 365** | `azurerm_sentinel_data_connector_dynamics_365` | — |
| **Cloudflare (CCF)** | `azapi_resource` (`Microsoft.SecurityInsights/dataConnectors`, kind `StorageAccountBlobContainer`) | Cloudflare Enterprise (Logpush), Content Hub solution, first-party SP — see dedicated section |

### Connectors Tracked But Deployed Elsewhere

These are managed via AMA DCRs, azapi, diagnostic settings, or Logic Apps:
- Windows Security Events, Syslog via AMA, Windows Server DNS
- Entra ID Protection (via azapi), Azure SQL Database
- NSG logs, MISP2Sentinel

## Resources Created

| Resource | Mode | Description |
|----------|------|-------------|
| `azurerm_sentinel_log_analytics_workspace_onboarding.this` | 1 | Sentinel onboarding |
| 8× data connectors | conditional | Various Sentinel connectors |
| `azurerm_sentinel_watchlist.this` | for_each | Watchlists |
| `time_sleep.wait_for_sentinel_onboarding` | 1 | 120s wait after onboarding |
| `azurerm_storage_account.cloudflare` + container + 2 queues | conditional | Logpush landing zone (SAS auth, TLS 1.2, no public blobs) |
| `azurerm_eventgrid_system_topic.cloudflare` + subscription | conditional | BlobCreated events → storage queue (managed identity delivery) |
| 3× `azurerm_role_assignment` | conditional | Event Grid queue sender + Sentinel first-party app (blob reader, queue contributor) |
| `azurerm_monitor_data_collection_endpoint.cloudflare` | conditional | DCE for log ingestion |
| `azapi_resource.cloudflare_table` | conditional | Custom table `CloudflareV2_CL` (495 columns) |
| `azapi_resource.cloudflare_dcr` | conditional | DCR: stream `Custom-Cloudflare` → transform KQL → LAW |
| `azapi_resource.cloudflare_connector` | conditional | CCF data connector `CloudflareUsingBlob` |

## Inputs

### Required

| Variable | Type | Description |
|----------|------|-------------|
| `log_analytics_workspace_id` | `string` | LAW resource ID |
| `log_analytics_workspace_name` | `string` | LAW name |
| `resource_group_name` | `string` | LAW resource group |

### Connectors

| Variable | Type | Default | Description |
|----------|------|---------|-------------|
| `data_connectors` | `object` (17 fields) | Most disabled | Feature flags per connector (incl. `cloudflare`) |
| `defender_for_cloud_subscriptions` | `map(string)` | `{}` | Sub name → sub ID for multi-sub Defender connector |
| `cloudflare_ccf` | `object` | `null` | Cloudflare CCF configuration — required when `data_connectors.cloudflare = true` (see dedicated section) |
| `content_hub_solutions` | `set(string)` | `[]` | Content IDs of Content Hub solutions to install on the workspace (templates only; connectors and rules still have to be enabled). Installed once, later versions are updated from the Content Hub |

### Features

| Variable | Type | Default | Description |
|----------|------|---------|-------------|
| `watchlists` | `map(object)` | `{}` | Watchlist definitions |
| `customer_managed_key_enabled` | `bool` | `false` | CMK for Sentinel |
| `enable_ueba` | `bool` | `false` | UEBA toggle |
| `ueba_data_sources` | `list(string)` | AuditLogs, AzureActivity, SigninLogs | UEBA sources |

## Outputs

| Output | Description |
|--------|-------------|
| `sentinel_onboarding_id` | Onboarding resource ID |
| `data_connectors_status` | Map of all 15 connectors to enabled/disabled |
| `enabled_connectors` | List of enabled connector names |
| `connector_ids` | Map of connector name to resource IDs |
| `watchlist_ids` | Watchlist name to ID map |
| `configuration_summary` | Full summary with counts |
| `cloudflare_logpush_destination` | Blob container URL for the Cloudflare Logpush job (append SAS token in the Cloudflare dashboard only) |
| `cloudflare_connector_id` | Resource ID of the Cloudflare CCF data connector |

## Cloudflare CCF Connector

Ingests Cloudflare logs into Sentinel via the **Codeless Connector Framework** (the legacy Azure Functions connector is unsupported since 2026-09-14).

```
Cloudflare Logpush (Enterprise) ──► Blob container (SAS) ──► Event Grid ──► Queue
                                                                             │
                                             Sentinel poller (Microsoft managed)
                                                                             │
                                                DCE + DCR ──► CloudflareV2_CL (LAW)
```

**No secret transits through Terraform**: the SAS token is entered only in the Cloudflare dashboard, and the connector authenticates with the Microsoft first-party app `4f05ce56-95b6-4612-9d98-a45c8cc33f9f` (ServicePrincipal auth).

### Enabling

```hcl
data_connectors = { cloudflare = true }
cloudflare_ccf = {
  storage_account_name  = "<globally-unique-name>"   # 3-24 lowercase alphanumeric
  location              = "<region>"
  sentinel_sp_object_id = "<object-id>"              # see prerequisites
  storage_allowed_ips   = []                         # optional: Cloudflare Logpush egress IPs
}
```

Set `cloudflare = false` (default) and nothing is created; disabling after deployment destroys the whole chain cleanly.

### Prerequisites (manual, once)

1. **Tenant admin** — ensure the first-party SP exists and get its object ID:
   `az ad sp show --id 4f05ce56-95b6-4612-9d98-a45c8cc33f9f --query id -o tsv`
   (if missing: `az ad sp create --id 4f05ce56-95b6-4612-9d98-a45c8cc33f9f`)
2. **Content Hub** — either set `cloudflare_ccf.install_content_hub_solution = true` (the module then deploys the "Cloudflare CCF" solution from the Sentinel catalog; later versions are updated from the Content Hub), or install the "Cloudflare" solution manually on the Sentinel workspace (provides the `CloudflareDefinition` connector definition, parser and analytics content). Do **not** click "Connect" — Terraform creates the connection.
3. **Cloudflare side** (Enterprise plan) — create a Logpush job per dataset targeting the `cloudflare_logpush_destination` output URL, with a SAS token (Create + Write) generated in the Azure portal and pasted **only** in the Cloudflare dashboard. Output format: gzip JSON (Logpush default).

### RBAC

No manual role assignment is needed for the first-party SP: the module grants it **Storage Blob Data Reader** and **Storage Queue Data Contributor** on the Cloudflare storage account (`azurerm_role_assignment` resources). The **deployment identity** (Brainboard SPN) however must hold, on the security subscription:

- **Microsoft Sentinel Contributor** — to create the data connector (already required for other azapi connectors)
- **Owner or User Access Administrator** — to create the role assignments (`Microsoft.Authorization/roleAssignments/write`); plain Contributor is NOT enough and the apply fails with `AuthorizationFailed`

### Client Actions — Before Deployment

| # | Action | Who (client side) | Detail | Where the result is applied |
|---|--------|-------------------|--------|-----------------------------|
| 1 | **Confirm Cloudflare Enterprise plan** | Cloudflare owner | Logpush only exists on this plan — blocking | Nothing to modify — confirmation to the platform team |
| 2 | **Choose the datasets to ingest** | Security / SOC | `firewall_events` + `dns_logs` recommended to start; `http_requests` = high volume and LAW cost | Nothing in Terraform (Azure chain is dataset-agnostic) — the choice is communicated for cost validation, then applied by the client in the **Cloudflare dashboard** after deployment (one Logpush job per dataset, see After table) |
| 3 | **Register the Microsoft first-party SP and provide its object ID** | Entra tenant admin | `az ad sp show --id 4f05ce56-95b6-4612-9d98-a45c8cc33f9f --query id -o tsv` (if missing: `az ad sp create --id 4f05ce56-...`) | Object ID sent to the platform team → Terraform variable **`cloudflare_sentinel_sp_object_id`** (orchestrator tfvars) |
| 4 | **Install the "Cloudflare" Content Hub solution** (skip when `install_content_hub_solution = true`) | Sentinel admin | Sentinel portal → Content Hub → "Cloudflare" → Install. Do **NOT** click "Connect" (Terraform creates the connection) | **Sentinel portal** only — nothing in Terraform |
| 5 | **Verify deployment identity rights** | Azure admin | The deployment SPN must hold **Owner or User Access Administrator** on the security subscription (role assignments) — plain Contributor fails the apply | **Azure RBAC** on the security subscription (portal or CLI) — nothing in Terraform |
| 6 | *(Optional)* **Provide Logpush egress IPs** | Cloudflare owner | IP ranges Logpush pushes from (Cloudflare docs/support). Adds network filtering on top of the SAS; without it, public endpoint protected by SAS only | IP list sent to the platform team → Terraform variable **`cloudflare_logpush_allowed_ips`** (orchestrator tfvars) → storage account `network_rules` (Deny + allowlist). Updatable at any time with a simple apply; if Cloudflare changes its egress IPs, pushes fail until the list is updated |

Once 1-5 are confirmed → deploy with `cloudflare = true` (~14 resources, 0 destroy).

### Client Actions — After Deployment

| # | Action | Who (client side) | Detail | Where the result is applied |
|---|--------|-------------------|--------|-----------------------------|
| 1 | **Generate the SAS token on the container** | Azure admin | Azure portal → storage account → `cloudflare-logs` container → Shared access tokens → permissions **Create + Write** only, defined lifetime (e.g. 12 months) | Generated in the **Azure portal**, pasted **only** into the Cloudflare dashboard (step 2) — never into Terraform, Brainboard, email or tickets |
| 2 | **Create the Logpush job(s)** | Cloudflare owner | One job **per dataset chosen in the Before table**, gzip JSON format (default), all jobs targeting the same container | **Cloudflare dashboard** → Analytics & Logs → Logpush → destination "Azure Blob Storage" → paste the `cloudflare_logpush_destination` output URL + the SAS token |
| 3 | **Verify ingestion** | SOC | ~10-15 min after activation: `CloudflareV2_CL \| take 10` in the workspace | Nothing to modify — read-only check in **Log Analytics** |
| 4 | **Track the SAS expiry date** | Operations | Calendar reminder before expiry: expired SAS = **silent ingestion stop**. Complement with an M04 KQL alert on `CloudflareV2_CL` data absence | On expiry: regenerate the SAS in the **Azure portal** (step 1) and update the destination in the **Cloudflare dashboard** (step 2) — no Terraform change |

**Golden rule**: the SAS token is entered **only** in the Cloudflare dashboard — never sent by email/ticket, never stored in Terraform or Brainboard.

### Schema files

The table/DCR schemas are extracted verbatim from the official Azure-Sentinel solution and shipped at the module root:

| File | Content |
|------|---------|
| `cloudflare_table_columns.json` | `CloudflareV2_CL` table schema (495 columns) |
| `cloudflare_dcr_streams.json` | DCR stream declaration `Custom-Cloudflare` (494 columns) |
| `cloudflare_dcr_transform.kql` | DCR transform KQL |

**Source:** [Azure-Sentinel / Solutions/Cloudflare/Data Connectors/CloudflareLog_CCF](https://github.com/Azure/Azure-Sentinel/tree/master/Solutions/Cloudflare/Data%20Connectors/CloudflareLog_CCF), pinned commit `247a02d6095b26cccfe3f4208a248aa239e6d141` (2026-08-17). Re-extract from the same path when the Content Hub solution is upgraded.

### Operational notes

- **SAS expiry = silent ingestion stop.** Track the expiry date; consider an M04 KQL alert on `CloudflareV2_CL` data absence.
- **Ingestion cost**: `http_requests` can be high-volume — choose Logpush datasets deliberately (`firewall_events`, `dns_logs` are usually reasonable).
- First data lands in `CloudflareV2_CL` ~10-15 min after the Logpush job is activated.
- The azapi connector resource uses `schema_validation_enabled = false` + `ignore_casing = true` to mitigate perpetual-diff on the SecurityInsights preview API — validate with two consecutive plans after apply.

## How to Use in the Orchestrator

Deployed conditionally via `local.s02_can_deploy` (requires M01 LAW). Deployed in the **security subscription** scope.

```hcl
module "s02_sentinel" {
  source = "git::https://github.com/samirbelkessa/Landing-Zone//Terraform-Azure-LZ/modules/Security/S02-sentinel?ref=main"

  # ── LAW (Sentinel workspace) ──
  log_analytics_workspace_id   = module.m01_log_analytics[0].id
  log_analytics_workspace_name = module.m01_log_analytics[0].name
  resource_group_name          = module.m01_log_analytics[0].resource_group_name

  # ── Data Connectors ──
  data_connectors = var.sentinel_data_connectors
  # Example:
  # {
  #   entra_id             = true
  #   defender_for_cloud   = true
  #   threat_intelligence  = true
  #   mcas                 = true
  #   office_365           = true
  #   m365_defender        = true
  #   defender_for_identity = false
  #   dynamics_365         = false
  # }

  # ── Multi-Subscription Defender Connector ──
  defender_for_cloud_subscriptions = {
    security     = var.existing_subscriptions["security"].subscription_id
    management   = var.existing_subscriptions["management"].subscription_id
    identity     = var.existing_subscriptions["identity"].subscription_id
    connectivity = var.existing_subscriptions["connectivity"].subscription_id
    client-prod  = var.existing_subscriptions["client-prod"].subscription_id
    client-dev   = var.existing_subscriptions["client-dev"].subscription_id
  }

  # ── UEBA ──
  enable_ueba       = var.sentinel_enable_ueba          # true
  ueba_data_sources = var.sentinel_ueba_data_sources     # ["AuditLogs", "AzureActivity", "SigninLogs"]

  # ── Watchlists ──
  watchlists = var.sentinel_watchlists    # {}

  # ── Cloudflare CCF (optional) ──
  cloudflare_ccf = var.sentinel_data_connectors.cloudflare ? {
    storage_account_name  = var.cloudflare_storage_account_name
    location              = var.default_location
    sentinel_sp_object_id = var.cloudflare_sentinel_sp_object_id
    storage_allowed_ips   = var.cloudflare_logpush_allowed_ips
  } : null

  # ── Conditional ──
  count = local.s02_can_deploy ? 1 : 0
  tags  = local.tags_management

  depends_on = [module.m01_log_analytics, module.l01-subscription-vending-v2, time_sleep.wait_for_security_rg]

  # azapi alias is REQUIRED (module declares the azapi provider for the Cloudflare
  # connector); without it the module inherits the default azapi provider, which
  # targets the wrong subscription.
  providers = {
    azurerm = azurerm.security
    azapi   = azapi.security
  }
}
```

### Activating Cloudflare from the Orchestrator

The orchestrator exposes the switch through `sentinel_data_connectors` plus three dedicated variables. To **enable**, set in the tfvars (or Brainboard variable values):

```hcl
sentinel_data_connectors = {
  # ... existing flags unchanged ...
  cloudflare = true
}

cloudflare_storage_account_name  = "<globally-unique-name>"   # 3-24 lowercase alphanumeric
cloudflare_sentinel_sp_object_id = "<object-id>"              # az ad sp show --id 4f05ce56-95b6-4612-9d98-a45c8cc33f9f --query id -o tsv
cloudflare_logpush_allowed_ips   = []                         # optional: restrict storage to Cloudflare egress IPs
```

Expected plan: **~14 resources to add, 0 destroy**. To **disable**, set `cloudflare = false` (default) — the whole ingestion chain is destroyed cleanly; the `CloudflareV2_CL` table and its ingested data are also removed, so export data first if retention matters.

After apply, retrieve the `cloudflare_logpush_destination` output and configure the Logpush job + SAS token in the Cloudflare dashboard (see Prerequisites).

### Additional Connectors (via azapi, outside S02)

Some connectors require `azapi` for deployment. Example: Entra ID Protection:

```hcl
resource "azapi_resource_action" "sentinel_entra_id_protection" {
  provider    = azapi.security
  type        = "Microsoft.SecurityInsights/dataConnectors@2024-03-01"
  resource_id = "${module.m01_log_analytics[0].id}/providers/Microsoft.SecurityInsights/dataConnectors/EntraIDProtection"
  method      = "PUT"
  body = {
    kind = "AzureActiveDirectory"
    properties = {
      tenantId = var.root_parent_id
      dataTypes = { alerts = { state = "Enabled" } }
    }
  }
  count = local.s02_can_deploy && var.sentinel_data_connectors.entra_id_protection ? 1 : 0
}
```

### Options Guide

| Option | When to change | Impact |
|--------|---------------|--------|
| `enable_ueba = true` | User behaviour analytics | UEBA anomaly detection on sign-in/activity |
| `data_connectors.office_365 = true` | Microsoft 365 security | Exchange + SharePoint + Teams logs |
| `data_connectors.m365_defender = true` | M365 Defender integration | Endpoint detection alerts in Sentinel |
| `data_connectors.cloudflare = true` + `cloudflare_ccf` | Cloudflare log ingestion | Full Logpush → Blob → Sentinel chain (~14 resources) |
| `defender_for_cloud_subscriptions` | Add new client subscriptions | Per-sub Defender connector to Sentinel |
| `watchlists = {...}` | Threat intelligence lists | Custom watchlists for hunting queries |
| `customer_managed_key_enabled = true` | CMK requirement | Encrypts Sentinel data with customer key |

## Dependencies

- **Upstream:** M01 (LAW with SecurityInsights solution), S01 (Defender status)
- **Downstream:** None

## Implementation Notes

- **120s `time_sleep`** after onboarding — Sentinel takes time to fully initialise
- **Defender for Cloud connector uses `for_each`** on `defender_for_cloud_subscriptions` — one connector per subscription
- **All connectors `depends_on`** the onboarding or time_sleep resource
- **Office 365** enables all three sources: Exchange, SharePoint, Teams
- **17 boolean flags** in `data_connectors` — 8 deployed natively (azurerm), Cloudflare deployed via azapi in this module, remainder tracked for status
- **Providers**: the module declares `azurerm`, `azapi` and `time` — callers must pass both `azurerm` and `azapi` aliases explicitly
- **Cloudflare storage account** is Terrascan-sensitive (SAS over public endpoint): `allow_nested_items_to_be_public = false`, TLS 1.2, private container, optional IP allowlist — same false-positive family as M08 (AC_AZURE_0366 skipped at platform level)
