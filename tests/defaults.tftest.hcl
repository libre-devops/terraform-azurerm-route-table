# Plan-time tests for the module. The azurerm provider is mocked, so no credentials, no
# features block, and no cloud calls are needed:
#   terraform init -backend=false && terraform test

mock_provider "azurerm" {}

variables {
  resource_group_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-ldo-uks-tst-001"
  location          = "uksouth"
  name              = "rt-ldo-uks-tst-001"

  # A route or a subnet association keeps the table from being inert (the check block warns otherwise).
  routes = {
    "to-firewall" = {
      address_prefix         = "0.0.0.0/0"
      next_hop_type          = "VirtualAppliance"
      next_hop_in_ip_address = "10.0.0.4"
    }
  }
  subnet_associations = {
    "snet-app" = "/subscriptions/0000/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/snet-app"
  }
}

run "creates_route_table_with_secure_defaults" {
  command = plan

  assert {
    condition     = azurerm_route_table.this.bgp_route_propagation_enabled == true
    error_message = "BGP route propagation should default to enabled (the provider default)."
  }

  assert {
    condition     = output.resource_group_name == "rg-ldo-uks-tst-001"
    error_message = "resource_group_name should be parsed from resource_group_id."
  }
}

run "routes_and_associations_created_from_maps" {
  command = plan

  assert {
    condition     = length(azurerm_route_table.this.route) == 1 && length(azurerm_subnet_route_table_association.this) == 1
    error_message = "One route and one subnet association should be created from the maps."
  }
}

run "rejects_invalid_next_hop_type" {
  command = plan

  variables {
    routes = {
      "bad" = {
        address_prefix = "10.0.0.0/8"
        next_hop_type  = "NotARealHop"
      }
    }
    subnet_associations = {}
  }

  expect_failures = [var.routes]
}

run "rejects_virtual_appliance_without_ip" {
  command = plan

  variables {
    routes = {
      "nva" = {
        address_prefix = "0.0.0.0/0"
        next_hop_type  = "VirtualAppliance"
      }
    }
    subnet_associations = {}
  }

  expect_failures = [var.routes]
}

run "rejects_next_hop_ip_when_not_virtual_appliance" {
  command = plan

  variables {
    routes = {
      "local" = {
        address_prefix         = "10.0.0.0/8"
        next_hop_type          = "VnetLocal"
        next_hop_in_ip_address = "10.0.0.4"
      }
    }
    subnet_associations = {}
  }

  expect_failures = [var.routes]
}
