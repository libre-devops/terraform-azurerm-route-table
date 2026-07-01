# A single route table plus its user-defined routes and, optionally, its subnet associations. Routes
# are defined inline (keyed by route name), so this module owns the whole route set; do not also use
# standalone azurerm_route resources against the same table (the provider forbids mixing them).
# Subnets are owned by the network / subnet modules; this one can associate the table with them by id.
# Associations are keyed by subnet name (static keys), so the ids in the values may be computed in the
# same apply without breaking for_each. The resource group is passed by id and parsed.
locals {
  rg                  = provider::azurerm::parse_resource_id(var.resource_group_id)
  resource_group_name = local.rg.resource_group_name
}

resource "azurerm_route_table" "this" {
  resource_group_name = local.resource_group_name
  location            = var.location
  tags                = var.tags

  name                          = var.name
  bgp_route_propagation_enabled = var.bgp_route_propagation_enabled

  dynamic "route" {
    for_each = var.routes

    content {
      name                   = route.key
      address_prefix         = route.value.address_prefix
      next_hop_type          = route.value.next_hop_type
      next_hop_in_ip_address = route.value.next_hop_in_ip_address
    }
  }
}

resource "azurerm_subnet_route_table_association" "this" {
  for_each = var.subnet_associations

  subnet_id      = each.value
  route_table_id = azurerm_route_table.this.id
}
