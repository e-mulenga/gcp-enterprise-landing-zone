locals {
  subnets = merge(
    {
      "${var.name}-public-${var.region}"  = { region = var.region, cidr = var.public_cidr, tier = "public" }
      "${var.name}-private-${var.region}" = { region = var.region, cidr = var.private_cidr, tier = "private" }
    },
    var.dr_private_cidr == null ? {} : {
      "${var.name}-private-${var.dr_region}" = { region = var.dr_region, cidr = var.dr_private_cidr, tier = "private" }
    },
  )

  private_primary = "${var.name}-private-${var.region}"
  all_cidrs       = [for s in local.subnets : s.cidr]
}

resource "google_compute_network" "this" {
  #checkov:skip=CKV2_GCP_18:Firewall rules are defined in firewall.tf and attached to this network.

  project                 = var.project_id
  name                    = "${var.name}-vpc"
  description             = "Landing Zone Lite network"
  auto_create_subnetworks = false
  routing_mode            = "GLOBAL"
}

resource "google_compute_subnetwork" "this" {
  for_each = local.subnets

  project                  = var.project_id
  name                     = each.key
  region                   = each.value.region
  network                  = google_compute_network.this.id
  ip_cidr_range            = each.value.cidr
  private_ip_google_access = true

  log_config {
    aggregation_interval = "INTERVAL_10_MIN"
    flow_sampling        = var.flow_log_sampling
    metadata             = "INCLUDE_ALL_METADATA"
  }
}

resource "google_compute_router" "this" {
  count = var.enable_nat ? 1 : 0

  project = var.project_id
  name    = "${var.name}-${var.region}-router"
  region  = var.region
  network = google_compute_network.this.id
}

# Outbound internet for the private subnet only. Private Google Access reaches Google APIs without NAT.
resource "google_compute_router_nat" "this" {
  count = var.enable_nat ? 1 : 0

  project                            = var.project_id
  name                               = "${var.name}-${var.region}-nat"
  router                             = google_compute_router.this[0].name
  region                             = var.region
  nat_ip_allocate_option             = "AUTO_ONLY"
  source_subnetwork_ip_ranges_to_nat = "LIST_OF_SUBNETWORKS"

  subnetwork {
    name                    = google_compute_subnetwork.this[local.private_primary].id
    source_ip_ranges_to_nat = ["ALL_IP_RANGES"]
  }

  log_config {
    enable = true
    filter = "ERRORS_ONLY"
  }
}
