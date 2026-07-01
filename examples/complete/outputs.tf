output "calculated_subnets" {
  description = "The subnets the calculator carved (name, cidr, and whether each is pinned)."
  value       = { for name, s in module.subnet_calculator.subnets : name => { cidr = s.cidr, pinned = s.pinned } }
}

output "route_table_id" {
  description = "The id of the route table."
  value       = module.route_table.id
}

output "routes" {
  description = "The route blocks defined on the table."
  value       = module.route_table.routes
}

output "subnet_association_ids" {
  description = "The subnet route table association ids."
  value       = module.route_table.subnet_association_ids
}

output "tags" {
  description = "The tags applied to the resources."
  value       = module.tags.tags
}
