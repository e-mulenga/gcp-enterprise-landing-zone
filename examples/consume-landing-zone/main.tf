terraform {
  required_version = ">= 1.16.0, < 2.0.0"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 8.12"
    }
  }
}

variable "state_bucket" {
  type        = string
  description = "State bucket created by bootstrap."
}

variable "environment" {
  type        = string
  description = "Landing zone environment to consume: dev, test or prod."
  default     = "dev"
}

data "terraform_remote_state" "landing_zone" {
  backend = "gcs"

  config = {
    bucket = var.state_bucket
    prefix = "gcp-enterprise-landing-zone/${var.environment}"
  }
}

locals {
  lz = data.terraform_remote_state.landing_zone.outputs.Outputs
}

provider "google" {
  project = local.lz.landing_zone.project_id
  region  = local.lz.landing_zone.regions.primary
}

# Example: a Compute Engine instance with no external IP in the private subnet,
# running as the platform service account.
resource "google_compute_instance" "example" {
  name         = "${local.lz.landing_zone.naming.name}-example"
  machine_type = "e2-micro"
  zone         = "${local.lz.landing_zone.regions.primary}-a"
  labels       = local.lz.landing_zone.labels

  #checkov:skip=CKV_GCP_38:Example only. Production disks should use CMEK through kms_key_self_link.

  metadata = {
    block-project-ssh-keys = "true"
    enable-oslogin         = "TRUE"
  }

  boot_disk {
    initialize_params {
      image = "debian-cloud/debian-12"
    }
  }

  network_interface {
    subnetwork = local.lz.networking.subnet_ids[local.lz.networking.private_subnet_names[0]]
  }

  service_account {
    email  = local.lz.identity.platform_sa_email
    scopes = ["cloud-platform"]
  }

  shielded_instance_config {
    enable_secure_boot          = true
    enable_vtpm                 = true
    enable_integrity_monitoring = true
  }
}
