output "vault_id" {
  value       = azurerm_key_vault.this.id
  description = "ARM resource ID of the vault."
}

output "vault_name" {
  value       = azurerm_key_vault.this.name
  description = "Vault name."
}

output "vault_uri" {
  value       = azurerm_key_vault.this.vault_uri
  description = "Vault data-plane URI."
}

output "location" {
  value       = azurerm_key_vault.this.location
  description = "Azure region."
}

output "private_endpoint_id" {
  value       = try(azurerm_private_endpoint.vault[0].id, null)
  description = "Private endpoint ID when enabled."
}
