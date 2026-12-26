variable "subscription_id" {
  type        = string
  description = "Azure subscription ID."
}
variable "tenant_id" {
  type        = string
  description = "Microsoft Entra tenant ID."
}
variable "vault_name" {
  type        = string
  description = "Globally unique vault name."
}
variable "owner" {
  type    = string
  default = "example-team"
}
variable "private_endpoint" {
  type = object({
    subnet_id            = string
    private_dns_zone_ids = optional(list(string), [])
  })
  default = null
}

resource "azurerm_resource_group" "example" {
  name     = "example-vault-rg"
  location = "westeurope"
}

module "vault" {
  source    = "../"
  name      = var.vault_name
  tenant_id = var.tenant_id
  resource_group = {
    name     = azurerm_resource_group.example.name
    location = azurerm_resource_group.example.location
  }
  tags             = { owner = var.owner }
  private_endpoint = var.private_endpoint
}
