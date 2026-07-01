output "route_table_id" {
  description = "The id of the route table."
  value       = module.route_table.id
}

output "subnet_association_ids" {
  description = "The subnet route table association ids."
  value       = module.route_table.subnet_association_ids
}
