variable "bgp_route_propagation_enabled" {
  description = "Whether to propagate routes learned by BGP (for example from an ExpressRoute or VPN gateway) onto this table. Disable it when you want the table's own routes to fully control traffic, for example when forcing everything through a network virtual appliance."
  type        = bool
  default     = true
}

variable "location" {
  description = "Azure region for the route table."
  type        = string
}

variable "name" {
  description = "Name of the route table."
  type        = string
}

variable "resource_group_id" {
  description = "Resource id of the resource group to create the route table in. The name and subscription are parsed from it (pass the rg module's ids output)."
  type        = string

  validation {
    condition     = try(provider::azurerm::parse_resource_id(var.resource_group_id).resource_type, "") == "resourceGroups"
    error_message = "resource_group_id must be a resource group id of the form /subscriptions/<sub>/resourceGroups/<name>."
  }
}

variable "routes" {
  description = "User-defined routes to create in the table, keyed by route name. next_hop_in_ip_address is required when next_hop_type is VirtualAppliance and must be omitted otherwise."
  type = map(object({
    address_prefix         = string
    next_hop_type          = string
    next_hop_in_ip_address = optional(string)
  }))
  default = {}

  validation {
    condition     = alltrue([for r in values(var.routes) : contains(["VirtualNetworkGateway", "VnetLocal", "Internet", "VirtualAppliance", "None"], r.next_hop_type)])
    error_message = "Each route next_hop_type must be one of VirtualNetworkGateway, VnetLocal, Internet, VirtualAppliance, or None."
  }

  validation {
    condition     = alltrue([for r in values(var.routes) : r.next_hop_type == "VirtualAppliance" ? r.next_hop_in_ip_address != null : r.next_hop_in_ip_address == null])
    error_message = "next_hop_in_ip_address is required when next_hop_type is VirtualAppliance, and must be omitted for every other next_hop_type."
  }
}

variable "subnet_associations" {
  description = "Subnets to associate this route table with, keyed by subnet name with the subnet id as the value (ids may be computed in the same apply; the static keys keep for_each valid). Leave empty to associate the table elsewhere, for example from the network or subnet module."
  type        = map(string)
  default     = {}
}

variable "tags" {
  description = "Tags to apply to the route table."
  type        = map(string)
  default     = {}
}
