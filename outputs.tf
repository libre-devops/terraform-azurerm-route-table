output "id" {
  description = "The id of the route table."
  value       = azurerm_route_table.this.id
}

output "name" {
  description = "The name of the route table."
  value       = azurerm_route_table.this.name
}

output "resource_group_name" {
  description = "Resource group name parsed from resource_group_id."
  value       = local.resource_group_name
}

output "route_table" {
  description = "The full azurerm_route_table resource."
  value       = azurerm_route_table.this
}

output "routes" {
  description = "The route blocks defined on the table."
  value       = azurerm_route_table.this.route
}

output "subnet_association_ids" {
  description = "Map of subnet name to subnet route table association id (only the associations this module creates)."
  value       = { for k, a in azurerm_subnet_route_table_association.this : k => a.id }
}

output "subnets" {
  description = "The ids of the subnets associated with this route table (as reported by Azure, including associations made elsewhere)."
  value       = azurerm_route_table.this.subnets
}

output "subscription_id" {
  description = "Subscription id parsed from resource_group_id."
  value       = local.rg.subscription_id
}

output "tags" {
  description = "The tags applied to the route table."
  value       = azurerm_route_table.this.tags
}
