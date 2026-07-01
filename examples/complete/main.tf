locals {
  location    = lookup(var.regions, var.loc, "uksouth")
  rg_name     = "rg-${var.short}-${var.loc}-${terraform.workspace}-002"
  vnet_name   = "vnet-${var.short}-${var.loc}-${terraform.workspace}-002"
  rt_name     = "rt-${var.short}-${var.loc}-${terraform.workspace}-002"
  subnet_app  = "snet-app-${local.vnet_name}"
  subnet_data = "snet-data-${local.vnet_name}"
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
  version = "~> 4.0"

  resource_groups = [{ name = local.rg_name, location = local.location, tags = module.tags.tags }]
}

module "network" {
  source  = "libre-devops/network/azurerm"
  version = "~> 4.0"

  resource_group_id = module.rg.ids[local.rg_name]
  location          = local.location
  tags              = module.tags.tags

  vnet_name     = local.vnet_name
  address_space = ["10.60.0.0/16"]
  subnets = {
    (local.subnet_app)  = { address_prefixes = ["10.60.1.0/24"] }
    (local.subnet_data) = { address_prefixes = ["10.60.2.0/24"] }
  }
}

# Complete call: a route table exercising every next_hop_type, BGP propagation disabled so the
# table's routes fully control traffic, associated with both subnets.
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
      next_hop_in_ip_address = "10.60.1.4"
    }
    # Keep intra-VNet traffic local.
    "vnet-local" = {
      address_prefix = "10.60.0.0/16"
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

  subnet_associations = {
    (local.subnet_app)  = module.network.subnet_ids[local.subnet_app]
    (local.subnet_data) = module.network.subnet_ids[local.subnet_data]
  }
}
