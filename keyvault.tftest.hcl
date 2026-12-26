mock_provider "azurerm" {
  mock_resource "azurerm_key_vault" {
    defaults = { id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/example-rg/providers/Microsoft.KeyVault/vaults/example-vault" }
  }
}

variables {
  name      = "example-vault"
  tenant_id = "00000000-0000-0000-0000-000000000002"
  resource_group = {
    name     = "example-rg"
    location = "westeurope"
    tags     = { owner = "example-team" }
  }
}

run "secure_defaults" {
  command = apply
  assert {
    condition     = azurerm_key_vault.this.rbac_authorization_enabled && azurerm_key_vault.this.purge_protection_enabled && !azurerm_key_vault.this.public_network_access_enabled
    error_message = "The vault must use RBAC, purge protection, and disable public network access by default."
  }
  assert {
    condition     = azurerm_key_vault.this.network_acls[0].default_action == "Deny" && azurerm_key_vault.this.soft_delete_retention_days == 90 && azurerm_key_vault.this.tags.owner == "example-team"
    error_message = "The default ACL, retention and tags must be preserved."
  }
}

run "private_endpoint_and_role" {
  command = apply
  variables {
    private_endpoint = {
      subnet_id            = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/example-rg/providers/Microsoft.Network/virtualNetworks/example-vnet/subnets/private-endpoints"
      private_dns_zone_ids = ["/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/example-rg/providers/Microsoft.Network/privateDnsZones/privatelink.vaultcore.azure.net"]
    }
    role_assignments = {
      reader = { principal_id = "00000000-0000-0000-0000-000000000003", role_definition_name = "Key Vault Reader" }
    }
    log_analytics_workspace_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/example-rg/providers/Microsoft.OperationalInsights/workspaces/example"
  }
  assert {
    condition     = contains(azurerm_private_endpoint.vault[0].private_service_connection[0].subresource_names, "vault") && length(azurerm_private_endpoint.vault[0].private_dns_zone_group) == 1
    error_message = "Private endpoint and caller-provided DNS zone must be configured."
  }
  assert {
    condition     = azurerm_role_assignment.vault["reader"].scope == output.vault_id && azurerm_monitor_diagnostic_setting.vault[0].target_resource_id == output.vault_id
    error_message = "Role assignment and diagnostics must be scoped to the vault."
  }
}
