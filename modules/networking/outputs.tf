output "vpc_id" {
  description = "Network ID."
  value       = google_compute_network.this.id
}

output "vpc_name" {
  description = "Network name."
  value       = google_compute_network.this.name
}

output "vpc_self_link" {
  description = "Network self link."
  value       = google_compute_network.this.self_link
}

output "subnet_ids" {
  description = "Subnet IDs keyed by subnet name."
  value       = { for k, s in google_compute_subnetwork.this : k => s.id }
}

output "subnet_names" {
  description = "All subnet names."
  value       = sort(keys(google_compute_subnetwork.this))
}

output "private_subnet_names" {
  description = "Private subnet names."
  value       = sort([for k, s in local.subnets : k if s.tier == "private"])
}

output "public_subnet_names" {
  description = "Public subnet names."
  value       = sort([for k, s in local.subnets : k if s.tier == "public"])
}

output "subnets" {
  description = "Subnet details keyed by name."
  value = {
    for k, s in google_compute_subnetwork.this : k => {
      id        = s.id
      self_link = s.self_link
      region    = s.region
      cidr      = s.ip_cidr_range
      tier      = local.subnets[k].tier
    }
  }
}

output "router_name" {
  description = "Cloud Router name, or null when NAT is disabled."
  value       = one(google_compute_router.this[*].name)
}

output "nat_name" {
  description = "Cloud NAT name, or null when NAT is disabled."
  value       = one(google_compute_router_nat.this[*].name)
}
