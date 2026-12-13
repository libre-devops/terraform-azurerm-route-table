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
