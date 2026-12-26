# Azure Key Vault

This Azure Key Vault module uses Entra RBAC, private network access by default, purge protection and 90-day soft deletion. The caller supplies its tenant, resource group and vault name. Existing Azure Private DNS zones can be attached through an optional private endpoint. Role assignments and Log Analytics diagnostics are opt-in.

## Usage

See [example.d](example.d/) for a deployable root. Set `subscription_id`, `tenant_id`, and `vault_name` in the workspace or your local environment. Supply an existing private endpoint subnet and zone IDs to enable network access. The module does not store secret contents or grant broad permissions automatically.

Review existing state addresses and input compatibility before migrating a vault.

## Verification

Run `scripts/verify.sh` with the tools in `.tool-versions`. Terraform and OpenTofu mocks cover secure defaults, RBAC, private endpoint DNS integration and diagnostics. `scripts/verify-emulator.sh` exercises the supported vault ARM resource lifecycle against a local emulator. Actual private connectivity and permissions require Azure.

## License

[Apache-2.0](LICENSE) · [Source and releases](https://github.com/vhco-pro/terraform-azurerm-keyvault)

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.5.0 |
| <a name="requirement_azurerm"></a> [azurerm](#requirement\_azurerm) | ~> 5.0 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_azurerm"></a> [azurerm](#provider\_azurerm) | ~> 5.0 |

## Modules

No modules.

## Resources

| Name | Type |
| ---- | ---- |
| [azurerm_key_vault.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/key_vault) | resource |
| [azurerm_monitor_diagnostic_setting.vault](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/monitor_diagnostic_setting) | resource |
| [azurerm_private_endpoint.vault](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/private_endpoint) | resource |
| [azurerm_role_assignment.vault](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/role_assignment) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_log_analytics_workspace_id"></a> [log\_analytics\_workspace\_id](#input\_log\_analytics\_workspace\_id) | Optional destination workspace for vault audit logs and metrics. | `string` | `null` | no |
| <a name="input_name"></a> [name](#input\_name) | Globally unique Azure Key Vault name. | `string` | n/a | yes |
| <a name="input_network_acls"></a> [network\_acls](#input\_network\_acls) | Explicitly allowed public IP ranges and service-endpoint subnets. The default action is Deny. | <pre>object({<br/>    bypass                     = optional(string, "None")<br/>    ip_rules                   = optional(set(string), [])<br/>    virtual_network_subnet_ids = optional(set(string), [])<br/>  })</pre> | `{}` | no |
| <a name="input_private_endpoint"></a> [private\_endpoint](#input\_private\_endpoint) | Optional endpoint in a caller-owned subnet with existing private DNS zones. | <pre>object({<br/>    subnet_id            = string<br/>    location             = optional(string)<br/>    private_dns_zone_ids = optional(list(string), [])<br/>  })</pre> | `null` | no |
| <a name="input_public_network_access_enabled"></a> [public\_network\_access\_enabled](#input\_public\_network\_access\_enabled) | Allow the public endpoint subject to the supplied network ACLs. | `bool` | `false` | no |
| <a name="input_purge_protection_enabled"></a> [purge\_protection\_enabled](#input\_purge\_protection\_enabled) | Prevent permanent purge during the retention period. | `bool` | `true` | no |
| <a name="input_resource_group"></a> [resource\_group](#input\_resource\_group) | Resource group containing the Key Vault. | <pre>object({<br/>    name     = string<br/>    location = string<br/>    tags     = optional(map(string), {})<br/>  })</pre> | n/a | yes |
| <a name="input_role_assignments"></a> [role\_assignments](#input\_role\_assignments) | Explicit Azure RBAC grants keyed by stable caller-defined names. | <pre>map(object({<br/>    principal_id         = string<br/>    role_definition_name = string<br/>  }))</pre> | `{}` | no |
| <a name="input_sku_name"></a> [sku\_name](#input\_sku\_name) | Key Vault SKU. | `string` | `"standard"` | no |
| <a name="input_soft_delete_retention_days"></a> [soft\_delete\_retention\_days](#input\_soft\_delete\_retention\_days) | Retention period for deleted vault objects. | `number` | `90` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Additional resource tags. | `map(string)` | `{}` | no |
| <a name="input_tenant_id"></a> [tenant\_id](#input\_tenant\_id) | Microsoft Entra tenant ID used by the vault. | `string` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_location"></a> [location](#output\_location) | Azure region. |
| <a name="output_private_endpoint_id"></a> [private\_endpoint\_id](#output\_private\_endpoint\_id) | Private endpoint ID when enabled. |
| <a name="output_vault_id"></a> [vault\_id](#output\_vault\_id) | ARM resource ID of the vault. |
| <a name="output_vault_name"></a> [vault\_name](#output\_vault\_name) | Vault name. |
| <a name="output_vault_uri"></a> [vault\_uri](#output\_vault\_uri) | Vault data-plane URI. |
<!-- END_TF_DOCS -->
