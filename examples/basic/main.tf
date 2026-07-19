# Example: enforce TLS 1.2 on an EXISTING storage account without owning its lifecycle.
# The CALLER configures the azapi provider + auth. Plan-only: a human applies from CI.

terraform {
 required_version = ">= 1.12.0"
 required_providers {
 azapi = {
 source = "Azure/azapi"
 version = "~> 2.10"
 }
 }
}

provider "azapi" {
 enable_preflight = true
}

module "enforce_tls" {
 source = "../.."

 type = "Microsoft.Storage/storageAccounts@2025-06-01"
 resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-casey/providers/Microsoft.Storage/storageAccounts/stcaseyexample001"

 # Patch ONLY this property; everything else on the account is left untouched.
 body = {
 properties = {
 minimumTlsVersion = "TLS1_2"
 }
 }
}

output "patched_id" {
 value = module.enforce_tls.id
}
