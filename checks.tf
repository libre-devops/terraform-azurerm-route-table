# check blocks run after every plan and apply and emit a warning (without blocking) when an
# invariant is violated. They are the place to enforce module-wide consistency.

# A route table with neither routes nor subnet associations does nothing: it defines no routing and
# steers no subnet. (Associating the table from the network / subnet module instead is fine; this
# only warns when the table is inert from every angle.)
check "route_table_is_used" {
  assert {
    condition     = length(var.routes) > 0 || length(var.subnet_associations) > 0
    error_message = "The route table has no routes and no subnet associations, so it has no effect. Add a route, or associate it with a subnet (here or from the network/subnet module)."
  }
}
