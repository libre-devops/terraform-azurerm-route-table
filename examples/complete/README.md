<!--
  Header for the complete example README. Edit this file, then run `just docs`
  (or ./Sort-LdoTerraform.ps1 -IncludeExamples) to regenerate the section between the markers.
  The example's main.tf is embedded into the README automatically (see .terraform-docs.yml).
-->
<div align="center">
  <a href="https://libredevops.org">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://libredevops.org/assets/libre-devops-white.png">
      <img alt="Libre DevOps" src="https://libredevops.org/assets/libre-devops-black.png" width="200">
    </picture>
  </a>
</div>

# Complete example

Exercises the fuller surface of this module. The environment comes from the Terraform workspace
(`terraform.workspace`), not a variable. Run it with `just e2e complete`, which applies the stack
then always destroys it.

[![Terraform Registry](https://img.shields.io/badge/registry-libre--devops-7B42BC?logo=terraform&logoColor=white)](https://registry.terraform.io/namespaces/libre-devops)

<!-- BEGIN_TF_DOCS -->
## Example configuration

```hcl
locals {
  location  = lookup(var.regions, var.loc, "uksouth")
  rg_name   = "rg-${var.short}-${var.loc}-${terraform.workspace}-002"
  vnet_name = "vnet-${var.short}-${var.loc}-${terraform.workspace}-002"
  rt_name   = "rt-${var.short}-${var.loc}-${terraform.workspace}-002"

  # The firewall subnet is pinned by netnum in the calculator, so its CIDR never shifts when other
  # subnets are added or removed. It is the only subnet this route table steers.
  fw_subnet_name = "snet-fw-${local.vnet_name}"
}

module "tags" {
  source  = "libre-devops/tags/azurerm"
  version = "~> 4.0"

  environment     = "prd"
  cost_centre     = "1888/67"
  owner           = "platform@example.com"
  deployed_branch = var.deployed_branch
  deployed_repo   = var.deployed_repo
  additional_tags = { Application = "terraform-azurerm-route-table" }
}

module "rg" {
  source  = "libre-devops/rg/azurerm"
  version = "~> 5.0"

  resource_groups = [{ name = local.rg_name, location = local.location, tags = module.tags.tags }]
}

# Carve the subnets from one base CIDR. app and data pack sequentially (10.60.0.0/24, 10.60.1.0/24);
# fw is pinned at netnum 100 (10.60.100.0/24) so it stays put no matter what else changes.
module "subnet_calculator" {
  source  = "libre-devops/subnet-calculator/azurerm"
  version = "~> 4.0"

  base_cidr = "10.60.0.0/16"
  vnet_name = local.vnet_name
  subnets = [
    { purpose = "app", size = 24 },
    { purpose = "data", size = 24 },
    { purpose = "fw", size = 24, netnum = 100 },
  ]
}

module "network" {
  source  = "libre-devops/network/azurerm"
  version = "~> 5.0"

  resource_group_id = module.rg.ids[local.rg_name]
  location          = local.location
  tags              = module.tags.tags

  vnet_name = local.vnet_name

  # Base the vnet address space on the same CIDR the calculator carved from, and feed its
  # network_subnets output straight into the module's subnets input.
  address_space = [module.subnet_calculator.base_cidr]
  subnets       = module.subnet_calculator.network_subnets
}

# Complete call: a route table exercising every next_hop_type, BGP propagation disabled so the
# table's routes fully control traffic, associated with ONLY the pinned firewall subnet (selected by
# key from the calculator-driven network output).
module "route_table" {
  source = "../../"

  resource_group_id = module.rg.ids[local.rg_name]
  location          = local.location
  tags              = module.tags.tags

  name                          = local.rt_name
  bgp_route_propagation_enabled = false

  routes = {
    # Force all outbound through a firewall / network virtual appliance.
    "default-to-nva" = {
      address_prefix         = "0.0.0.0/0"
      next_hop_type          = "VirtualAppliance"
      next_hop_in_ip_address = "10.60.100.4"
    }
    # Keep intra-VNet traffic local.
    "vnet-local" = {
      address_prefix = module.subnet_calculator.base_cidr
      next_hop_type  = "VnetLocal"
    }
    # Send a specific public range straight out.
    "direct-internet" = {
      address_prefix = "20.0.0.0/8"
      next_hop_type  = "Internet"
    }
    # Blackhole a range.
    "blackhole" = {
      address_prefix = "192.168.0.0/16"
      next_hop_type  = "None"
    }
  }

  # Associate only the pinned firewall subnet: keyed by its name (static, so for_each is valid), with
  # the computed subnet id as the value.
  subnet_associations = {
    (local.fw_subnet_name) = module.network.subnet_ids[local.fw_subnet_name]
  }
}
```

## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.17.0, < 2.0.0 |
| <a name="requirement_azurerm"></a> [azurerm](#requirement\_azurerm) | >= 5.0.0, < 6.0.0 |

## Providers

No providers.

## Modules

| Name | Source | Version |
| ---- | ------ | ------- |
| <a name="module_network"></a> [network](#module\_network) | libre-devops/network/azurerm | ~> 5.0 |
| <a name="module_rg"></a> [rg](#module\_rg) | libre-devops/rg/azurerm | ~> 5.0 |
| <a name="module_route_table"></a> [route\_table](#module\_route\_table) | ../../ | n/a |
| <a name="module_subnet_calculator"></a> [subnet\_calculator](#module\_subnet\_calculator) | libre-devops/subnet-calculator/azurerm | ~> 4.0 |
| <a name="module_tags"></a> [tags](#module\_tags) | libre-devops/tags/azurerm | ~> 4.0 |

## Resources

No resources.

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_deployed_branch"></a> [deployed\_branch](#input\_deployed\_branch) | Git branch the deployment came from. Auto-filled in CI from TF\_VAR\_deployed\_branch. | `string` | `""` | no |
| <a name="input_deployed_repo"></a> [deployed\_repo](#input\_deployed\_repo) | Repository URL the deployment came from. Auto-filled in CI from TF\_VAR\_deployed\_repo. | `string` | `""` | no |
| <a name="input_loc"></a> [loc](#input\_loc) | Outfix: short Azure region code used in resource names (for example uks). | `string` | `"uks"` | no |
| <a name="input_regions"></a> [regions](#input\_regions) | Map of short region codes to Azure region slugs. | `map(string)` | <pre>{<br/>  "eus": "eastus",<br/>  "euw": "westeurope",<br/>  "uks": "uksouth",<br/>  "ukw": "ukwest"<br/>}</pre> | no |
| <a name="input_short"></a> [short](#input\_short) | Infix: short product code used in resource names. | `string` | `"ldo"` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_calculated_subnets"></a> [calculated\_subnets](#output\_calculated\_subnets) | The subnets the calculator carved (name, cidr, and whether each is pinned). |
| <a name="output_route_table_id"></a> [route\_table\_id](#output\_route\_table\_id) | The id of the route table. |
| <a name="output_routes"></a> [routes](#output\_routes) | The route blocks defined on the table. |
| <a name="output_subnet_association_ids"></a> [subnet\_association\_ids](#output\_subnet\_association\_ids) | The subnet route table association ids. |
| <a name="output_tags"></a> [tags](#output\_tags) | The tags applied to the resources. |
<!-- END_TF_DOCS -->
