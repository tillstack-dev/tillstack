terraform {
  required_version = "~> 1.17.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.16.0"
    }
  }

  # The storage account, container and key are passed in by scripts/lib.sh.
  backend "azurerm" {
    use_azuread_auth = true
  }
}
