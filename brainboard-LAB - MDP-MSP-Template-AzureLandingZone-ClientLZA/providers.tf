terraform {
  required_version = ">= 1.11.4"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 3.80.0"
    }

    azapi = {
      source  = "azure/azapi"
      version = ">= 2.8.0"
    }
    random = {
      source  = "hashicorp/random"
      version = ">= 3.5.0"
    }
  }

  # ════════════════════════════════════════════════════════════════════════════
  # Backend Configuration - Uncomment and configure for your environment
  # ════════════════════════════════════════════════════════════════════════════
  /*backend "azurerm" {
    subscription_id      = "ef7442e9-4d15-4a28-939a-f428a3d59487"  # ← Sub du Storage Account
    resource_group_name  = "rg-intelly-terraform-state"
    storage_account_name = "stintellytfstate"
    container_name       = "tfstate"
    key                  = "foundation.tfstate"
  }*/
}
provider "azurerm" {

  features {}

  # Optionnel - si tu veux spécifier la subscription
  # subscription_id = "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx"
}
provider "azurerm" {
  alias           = "management"
  subscription_id = var.existing_subscriptions["management"].subscription_id # Management subscription from existing_subscriptions

  features {
    resource_group {
      prevent_deletion_if_contains_resources = false
    }
    key_vault {
      purge_soft_delete_on_destroy = false
    }
    log_analytics_workspace {
      permanently_delete_on_destroy = false
    }
  }
}

provider "azurerm" {
  alias           = "connectivity"
  subscription_id = var.existing_subscriptions["connectivity"].subscription_id
  features {}
}

provider "azurerm" {
  alias           = "identity"
  subscription_id = var.existing_subscriptions["identity"].subscription_id
  features {}
}

provider "azurerm" {
  alias           = "security"
  subscription_id = var.existing_subscriptions["security"].subscription_id
  features {}
}

# =============================================================================
# SPOKE PROVIDERS — Client workload subscriptions (generic aliases)
# =============================================================================
# Convention:  azurerm.client_{environment}
# These aliases are referenced by L02 spoke module blocks in the orchestrator.
#
# To add a new spoke (e.g. staging), add:
#   provider "azurerm" {
#     alias           = "client_staging"
#     subscription_id = var.spoke_subscription_ids["staging"]
#     features {}
#   }
# =============================================================================

provider "azurerm" {
  alias                           = "client_dev"
  subscription_id                 = var.spoke_subscription_ids["dev"]
  resource_provider_registrations = "none"
  features {}
}





# =============================================================================
# PROVIDER AZAPI - For advanced Azure operations
# =============================================================================
provider "azapi" {
  subscription_id = var.existing_subscriptions["management"].subscription_id
}

provider "azapi" {
  alias           = "security"
  subscription_id = var.existing_subscriptions["security"].subscription_id
}

# =============================================================================
# PROVIDER RANDOM - For unique name generation
# =============================================================================
provider "random" {}