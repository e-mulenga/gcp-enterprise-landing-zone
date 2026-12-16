locals {
  code      = substr(var.environment, 0, 1)
  folder_id = var.org.folders[var.environment]
  regions   = var.org.regions

  # Compliance rule: customer-managed keys in prod; Google-managed keys in dev and test to manage cost.
  cmek_required = var.environment == "prod"

  labels = merge(var.labels, { environment = var.environment })

  host_apis = concat(
    [
      "compute.googleapis.com",
      "container.googleapis.com",
      "dns.googleapis.com",
      "networkmanagement.googleapis.com",
      "servicenetworking.googleapis.com",
    ],
    var.network.cloud_ids == null ? [] : ["ids.googleapis.com"],
  )
}

module "host" {
  source = "../project-factory"

  project_id            = "${var.prefix}-${local.code}-net-${var.project_suffix}"
  folder_id             = local.folder_id
  billing_account       = var.billing_account
  labels                = merge(local.labels, { application = "shared-vpc" })
  activate_apis         = local.host_apis
  protect               = var.protect_projects
  metrics_scope_project = var.org.projects.monitoring.id

  group_roles = {
    for group, roles in var.host_group_roles : var.org.groups[group] => roles
  }
}

module "network" {
  source = "../networking"

  project_id                  = module.host.project_id
  network_name                = "${var.environment}-shared-vpc"
  subnets                     = var.network.subnets
  proxy_only_subnets          = var.network.proxy_only_subnets
  nat_regions                 = { for alias in var.network.nat_regions : alias => local.regions[alias] }
  internal_ranges             = [var.network.address_space, var.org.hub.address_space]
  default_deny_egress         = var.network.default_deny_egress
  google_api_vip              = var.network.google_api_vip
  private_service_access_cidr = var.network.private_service_access_cidr
  cloud_ids                   = var.network.cloud_ids
  subnet_users                = local.subnet_users

  private_zones = {
    "${var.environment}-internal" = {
      domain              = "${var.environment}.${var.org.hub.dns_domain}"
      additional_networks = var.network.connect_to_hub ? [var.org.hub.network_id] : []
    }
  }

  peering_zones = var.network.connect_to_hub ? {
    "hub-internal" = {
      domain         = var.org.hub.dns_domain
      target_network = var.org.hub.network_id
    }
  } : {}
}

# Hub and spoke: environments reach the management network but not each other.
resource "google_compute_network_peering" "to_hub" {
  count = var.network.connect_to_hub ? 1 : 0

  name                 = "${var.environment}-to-hub"
  network              = module.network.network_self_link
  peer_network         = var.org.hub.network_self_link
  import_custom_routes = true
}

resource "google_compute_network_peering" "from_hub" {
  count = var.network.connect_to_hub ? 1 : 0

  name                 = "hub-to-${var.environment}"
  network              = var.org.hub.network_self_link
  peer_network         = module.network.network_self_link
  export_custom_routes = true

  depends_on = [google_compute_network_peering.to_hub]
}
