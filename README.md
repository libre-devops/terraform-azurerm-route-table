<!--
  Keep the title and badges OUTSIDE the centered <div>: the Terraform Registry's markdown renderer
  does not parse markdown inside an HTML block, so a # heading or [![badge]] in the div renders as
  literal text on the registry. Only the logo (HTML) goes in the div.
-->
<div align="center">
  <a href="https://libredevops.org">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://libredevops.org/assets/libre-devops-white.png">
      <img alt="Libre DevOps" src="https://libredevops.org/assets/libre-devops-black.png" width="300">
    </picture>
  </a>
</div>

# Terraform Azure Route Table

Creates an Azure route table with its user-defined routes and, optionally, its subnet associations.

[![CI](https://github.com/libre-devops/terraform-azurerm-route-table/actions/workflows/ci.yml/badge.svg)](https://github.com/libre-devops/terraform-azurerm-route-table/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/libre-devops/terraform-azurerm-route-table?sort=semver&label=release)](https://github.com/libre-devops/terraform-azurerm-route-table/releases/latest)
[![Terraform Registry](https://img.shields.io/badge/registry-libre--devops-7B42BC?logo=terraform&logoColor=white)](https://registry.terraform.io/namespaces/libre-devops)
[![License](https://img.shields.io/github/license/libre-devops/terraform-azurerm-route-table)](./LICENSE)

---

## Overview

A single route table plus its user-defined routes, keyed by route name. Optionally attach it to one or
more subnets: subnets are owned by the `network` / `subnet` modules, and this module **associates them
by id**. Associations are keyed by subnet name, so the ids in the values can be **computed in the same
apply** without breaking `for_each`. Routes are defined inline, so the module owns the whole route set;
`bgp_route_propagation_enabled` controls whether BGP-learned routes (from an ExpressRoute or VPN
gateway) are applied alongside them. Composes naturally with the `network`/`subnet` and `nat-gateway`
modules.

## Usage

```hcl
module "route_table" {
  source  = "libre-devops/route-table/azurerm"
  version = "~> 5.0"

  resource_group_id = module.rg.ids["rg-ldo-uks-prd-001"]
  location          = "uksouth"
  tags              = module.tags.tags

  name = "rt-ldo-uks-prd-001"

  routes = {
    "to-firewall" = {
      address_prefix         = "0.0.0.0/0"
      next_hop_type          = "VirtualAppliance"
      next_hop_in_ip_address = "10.0.0.4"
    }
  }

  subnet_associations = { "snet-app-vnet-ldo-uks-prd-001" = module.network.subnet_ids["snet-app-vnet-ldo-uks-prd-001"] }
}
```

## Examples

- [`examples/minimal`](./examples/minimal) - a route table with a single default route to a firewall,
  associated with one subnet.
- [`examples/complete`](./examples/complete) - a route table with several routes (VirtualAppliance,
  VnetLocal, Internet, None) and BGP propagation disabled, driving its subnets through the
  `subnet-calculator` (one pinned by `netnum`) and associating only that pinned firewall subnet.

## Developing

Local work needs **PowerShell 7+** and **[`just`](https://github.com/casey/just)**, because the recipes
wrap the [LibreDevOpsHelpers](https://www.powershellgallery.com/packages/LibreDevOpsHelpers)
PowerShell module (the same engine the `libre-devops/terraform-azure` action runs in CI). Install
just with `brew install just`, or `uv tool add rust-just` then `uv run just <recipe>`.

Run `just` to list recipes: `just update-ldo-pwsh` (install or force-update LibreDevOpsHelpers from
PSGallery), `just validate`, `just scan` (Trivy only), `just pwsh-analyze` (PSScriptAnalyzer only),
`just plan`, `just apply`, `just destroy`, `just e2e`, `just test`, and `just docs` (the
plan/apply/destroy recipes mirror the action, including the storage firewall dance; `just e2e`
applies an example then always destroys it, defaulting to `minimal`, so nothing is left running).
Releasing is also `just`:
`just increment-release [patch|minor|major]` bumps, tags, and publishes a GitHub release, and the
Terraform Registry picks up the tag.

## Security scan exceptions

This module is scanned with [Trivy](https://github.com/aquasecurity/trivy); HIGH and CRITICAL
findings fail the build. Any waiver is a deliberate, reviewed decision, never a way to quiet a
finding that should be fixed. Waivers live in [`.trivyignore.yaml`](./.trivyignore.yaml) (the
machine-applied source of truth, passed to Trivy with `--ignorefile`) and are mirrored in the table
below so the reason is auditable.

| Trivy ID | Resource | Finding | Justification |
|----------|----------|---------|---------------|
| _None_   |          |         |               |

To add an exception: add an entry to `.trivyignore.yaml` (`id`, optional `paths` to scope it, and a
`statement` recording why), then add a matching row here. Where the finding is out of this module's
scope, point the justification at the Libre DevOps module that does address it (for example the
private-endpoint module). Both the file and this table are reviewed in the pull request.

## Reference

The Requirements, Providers, Inputs, Outputs, and Resources below are generated by `terraform-docs`.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.17.0, < 2.0.0 |
| <a name="requirement_azurerm"></a> [azurerm](#requirement\_azurerm) | >= 5.0.0, < 6.0.0 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_azurerm"></a> [azurerm](#provider\_azurerm) | >= 5.0.0, < 6.0.0 |

## Modules

No modules.

## Resources

| Name | Type |
| ---- | ---- |
| [azurerm_route_table.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/route_table) | resource |
| [azurerm_subnet_route_table_association.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/subnet_route_table_association) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_bgp_route_propagation_enabled"></a> [bgp\_route\_propagation\_enabled](#input\_bgp\_route\_propagation\_enabled) | Whether to propagate routes learned by BGP (for example from an ExpressRoute or VPN gateway) onto this table. Disable it when you want the table's own routes to fully control traffic, for example when forcing everything through a network virtual appliance. | `bool` | `true` | no |
| <a name="input_location"></a> [location](#input\_location) | Azure region for the route table. | `string` | n/a | yes |
| <a name="input_name"></a> [name](#input\_name) | Name of the route table. | `string` | n/a | yes |
| <a name="input_resource_group_id"></a> [resource\_group\_id](#input\_resource\_group\_id) | Resource id of the resource group to create the route table in. The name and subscription are parsed from it (pass the rg module's ids output). | `string` | n/a | yes |
| <a name="input_routes"></a> [routes](#input\_routes) | User-defined routes to create in the table, keyed by route name. next\_hop\_in\_ip\_address is required when next\_hop\_type is VirtualAppliance and must be omitted otherwise. | <pre>map(object({<br/>    address_prefix         = string<br/>    next_hop_type          = string<br/>    next_hop_in_ip_address = optional(string)<br/>  }))</pre> | `{}` | no |
| <a name="input_subnet_associations"></a> [subnet\_associations](#input\_subnet\_associations) | Subnets to associate this route table with, keyed by subnet name with the subnet id as the value (ids may be computed in the same apply; the static keys keep for\_each valid). Leave empty to associate the table elsewhere, for example from the network or subnet module. | `map(string)` | `{}` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags to apply to the route table. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_id"></a> [id](#output\_id) | The id of the route table. |
| <a name="output_name"></a> [name](#output\_name) | The name of the route table. |
| <a name="output_resource_group_name"></a> [resource\_group\_name](#output\_resource\_group\_name) | Resource group name parsed from resource\_group\_id. |
| <a name="output_route_table"></a> [route\_table](#output\_route\_table) | The full azurerm\_route\_table resource. |
| <a name="output_routes"></a> [routes](#output\_routes) | The route blocks defined on the table. |
| <a name="output_subnet_association_ids"></a> [subnet\_association\_ids](#output\_subnet\_association\_ids) | Map of subnet name to subnet route table association id (only the associations this module creates). |
| <a name="output_subnets"></a> [subnets](#output\_subnets) | The ids of the subnets associated with this route table (as reported by Azure, including associations made elsewhere). |
| <a name="output_subscription_id"></a> [subscription\_id](#output\_subscription\_id) | Subscription id parsed from resource\_group\_id. |
| <a name="output_tags"></a> [tags](#output\_tags) | The tags applied to the route table. |
<!-- END_TF_DOCS -->
