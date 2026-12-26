resource "azurerm_key_vault" "this" {
  name                          = var.name
  location                      = var.resource_group.location
  resource_group_name           = var.resource_group.name
  tenant_id                     = var.tenant_id
  sku_name                      = var.sku_name
  rbac_authorization_enabled    = true
  public_network_access_enabled = var.public_network_access_enabled
  purge_protection_enabled      = var.purge_protection_enabled
  soft_delete_retention_days    = var.soft_delete_retention_days
  tags                          = merge(var.resource_group.tags, var.tags, { managed-by = "terraform" })

  network_acls {
    default_action             = "Deny"
    bypass                     = var.network_acls.bypass
    ip_rules                   = var.network_acls.ip_rules
    virtual_network_subnet_ids = var.network_acls.virtual_network_subnet_ids
  }
}

resource "azurerm_role_assignment" "vault" {
  for_each             = var.role_assignments
  scope                = azurerm_key_vault.this.id
  role_definition_name = each.value.role_definition_name
  principal_id         = each.value.principal_id
}

resource "azurerm_private_endpoint" "vault" {
  count               = var.private_endpoint == null ? 0 : 1
  name                = "${var.name}-pe"
  location            = coalesce(var.private_endpoint.location, var.resource_group.location)
  resource_group_name = var.resource_group.name
  subnet_id           = var.private_endpoint.subnet_id
  tags                = azurerm_key_vault.this.tags

  private_service_connection {
    name                           = "${var.name}-vault"
    private_connection_resource_id = azurerm_key_vault.this.id
    subresource_names              = ["vault"]
    is_manual_connection           = false
  }

  dynamic "private_dns_zone_group" {
    for_each = length(var.private_endpoint.private_dns_zone_ids) == 0 ? [] : [var.private_endpoint.private_dns_zone_ids]
    content {
      name                 = "vault"
      private_dns_zone_ids = private_dns_zone_group.value
    }
  }
}

resource "azurerm_monitor_diagnostic_setting" "vault" {
  count                      = var.log_analytics_workspace_id == null ? 0 : 1
  name                       = "key-vault-audit"
  target_resource_id         = azurerm_key_vault.this.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log {
    category_group = "audit"
  }

  enabled_metric {
    category = "AllMetrics"
  }
}
