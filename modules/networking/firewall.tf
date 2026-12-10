resource "google_compute_firewall" "deny_all_ingress" {
  project     = var.project_id
  name        = "${var.name}-deny-all-ingress"
  network     = google_compute_network.this.name
  description = "Default deny with logging. More specific allow rules have a lower priority number."
  direction   = "INGRESS"
  priority    = 65000

  source_ranges = ["0.0.0.0/0"]

  deny {
    protocol = "all"
  }

  log_config {
    metadata = "INCLUDE_ALL_METADATA"
  }
}

resource "google_compute_firewall" "allow_internal" {
  project     = var.project_id
  name        = "${var.name}-allow-internal"
  network     = google_compute_network.this.name
  description = "Traffic between the subnets of this network."
  direction   = "INGRESS"
  priority    = 1100

  source_ranges = local.all_cidrs

  allow {
    protocol = "icmp"
  }
  allow {
    protocol = "tcp"
  }
  allow {
    protocol = "udp"
  }

  log_config {
    metadata = "EXCLUDE_ALL_METADATA"
  }
}

# Administrative access goes through Identity-Aware Proxy, so no instance needs a public SSH port.
resource "google_compute_firewall" "allow_iap_admin" {
  project     = var.project_id
  name        = "${var.name}-allow-iap-admin"
  network     = google_compute_network.this.name
  description = "SSH and RDP from Identity-Aware Proxy only."
  direction   = "INGRESS"
  priority    = 1000

  source_ranges = var.iap_source_ranges

  allow {
    protocol = "tcp"
    ports    = ["22", "3389"]
  }

  log_config {
    metadata = "INCLUDE_ALL_METADATA"
  }
}

resource "google_compute_firewall" "allow_health_checks" {
  project     = var.project_id
  name        = "${var.name}-allow-health-checks"
  network     = google_compute_network.this.name
  description = "Google load balancer health checks for instances tagged allow-health-checks."
  direction   = "INGRESS"
  priority    = 1010

  source_ranges = ["130.211.0.0/22", "35.191.0.0/16"]
  target_tags   = ["allow-health-checks"]

  allow {
    protocol = "tcp"
  }

  log_config {
    metadata = "EXCLUDE_ALL_METADATA"
  }
}

resource "google_compute_firewall" "allow_public_web" {
  count = length(var.public_web_ports) == 0 ? 0 : 1

  project     = var.project_id
  name        = "${var.name}-allow-public-web"
  network     = google_compute_network.this.name
  description = "Internet traffic to instances tagged public-web."
  direction   = "INGRESS"
  priority    = 1200

  source_ranges = ["0.0.0.0/0"]
  target_tags   = ["public-web"]

  allow {
    protocol = "tcp"
    ports    = var.public_web_ports
  }

  log_config {
    metadata = "INCLUDE_ALL_METADATA"
  }
}
