variable "name" {
  type        = string
  description = "Globally unique Azure Key Vault name."
  validation {
    condition     = can(regex("^[A-Za-z][A-Za-z0-9-]{1,22}[A-Za-z0-9]$", var.name)) && !strcontains(var.name, "--")
    error_message = "Use 3 to 24 alphanumeric or hyphen characters, starting with a letter and ending with an alphanumeric character; consecutive hyphens are not allowed."
  }
}

variable "resource_group" {
  type = object({
    name     = string
    location = string
    tags     = optional(map(string), {})
  })
  description = "Resource group containing the Key Vault."
}

variable "tenant_id" {
  type        = string
  description = "Microsoft Entra tenant ID used by the vault."
}

variable "sku_name" {
  type        = string
  description = "Key Vault SKU."
  default     = "standard"
  validation {
    condition     = contains(["standard", "premium"], var.sku_name)
    error_message = "Use standard or premium."
  }
}

variable "public_network_access_enabled" {
  type        = bool
  description = "Allow the public endpoint subject to the supplied network ACLs."
  default     = false
}

variable "network_acls" {
  type = object({
    bypass                     = optional(string, "None")
    ip_rules                   = optional(set(string), [])
    virtual_network_subnet_ids = optional(set(string), [])
  })
  description = "Explicitly allowed public IP ranges and service-endpoint subnets. The default action is Deny."
  default     = {}
}

variable "purge_protection_enabled" {
  type        = bool
  description = "Prevent permanent purge during the retention period."
  default     = true
}

variable "soft_delete_retention_days" {
  type        = number
  description = "Retention period for deleted vault objects."
  default     = 90
  validation {
    condition     = var.soft_delete_retention_days >= 7 && var.soft_delete_retention_days <= 90 && floor(var.soft_delete_retention_days) == var.soft_delete_retention_days
    error_message = "Retention must be a whole number between 7 and 90 days."
  }
}

variable "private_endpoint" {
  type = object({
    subnet_id            = string
    location             = optional(string)
    private_dns_zone_ids = optional(list(string), [])
  })
  description = "Optional endpoint in a caller-owned subnet with existing private DNS zones."
  default     = null
}

variable "role_assignments" {
  type = map(object({
    principal_id         = string
    role_definition_name = string
  }))
  description = "Explicit Azure RBAC grants keyed by stable caller-defined names."
  default     = {}
}

variable "log_analytics_workspace_id" {
  type        = string
  description = "Optional destination workspace for vault audit logs and metrics."
  default     = null
}

variable "tags" {
  type        = map(string)
  description = "Additional resource tags."
  default     = {}
}
