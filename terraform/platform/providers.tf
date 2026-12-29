# The subscription comes from ARM_SUBSCRIPTION_ID, which scripts/lib.sh sets.
provider "azurerm" {
  features {}

  # Providers are registered once per subscription, not by Terraform.
  resource_provider_registrations = "none"
}
