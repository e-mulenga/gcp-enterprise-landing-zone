# Emits the same Outputs shape as the Lite landing zone from the enterprise landing zone state.
# Use it when you move to an organization so downstream repositories keep working unchanged.
terraform {
  required_version = ">= 1.16.0, < 2.0.0"
}

variable "enterprise_state_bucket" {
  type        = string
  description = "State bucket of the enterprise landing zone."
}

variable "environment" {
  type        = string
  description = "dev, test or prod."
}

variable "service_project_key" {
  type        = string
  description = "Key of the enterprise service project that replaces the Lite project."
}

variable "name_prefix" {
  type        = string
  description = "Naming prefix."
  default     = "citric-123456789012-org"
}

variable "organization" {
  type        = string
  description = "Logical organization name."
  default     = "citric-123456789012-org"
}

variable "kms_key_name" {
  type        = string
  description = "Key in the enterprise kms_key_ids map to expose, for example primary/shared."
  default     = "primary/shared"
}

data "terraform_remote_state" "org" {
  backend = "gcs"

  config = {
    bucket = var.enterprise_state_bucket
    prefix = "gcp-enterprise-landing-zone/org"
  }
}

data "terraform_remote_state" "env" {
  backend = "gcs"

  config = {
    bucket = var.enterprise_state_bucket
    prefix = "gcp-enterprise-landing-zone/${var.environment}"
  }
}

locals {
  org     = data.terraform_remote_state.org.outputs.landing_zone
  env     = data.terraform_remote_state.env.outputs.landing_zone
  project = local.env.service_projects[var.service_project_key]
  name    = "${var.name_prefix}-${var.environment}"
  kms_key = try(local.env.kms_key_ids[var.kms_key_name], null)

  subnet_names = sort(keys(local.env.network.subnets))
}

output "Outputs" {
  description = "Same shape as the Lite landing zone Outputs."
  value = {
    landing_zone = {
      schema_version = "1"
      tier           = "enterprise"
      project_id     = local.project.id
      project_number = local.project.number
      environment    = var.environment
      naming         = { prefix = var.name_prefix, name = local.name, project_name = local.name, organization = var.organization }
      regions        = local.env.regions
      labels         = local.env.labels
      state          = { bucket = var.enterprise_state_bucket, prefix = "gcp-enterprise-landing-zone/${var.environment}" }
    }

    networking = {
      vpc_id               = local.env.network.id
      vpc_name             = local.env.network.name
      vpc_self_link        = local.env.network.self_link
      subnet_ids           = { for k, s in local.env.network.subnets : k => s.id }
      subnet_names         = local.subnet_names
      private_subnet_names = local.subnet_names
      public_subnet_names  = []
      subnets              = local.env.network.subnets
      router_name          = null
      nat_name             = null
    }

    security = {
      kms_key_ring_id           = null
      kms_key_id                = local.kms_key
      kms_key_self_link         = local.kms_key == null ? null : "https://cloudkms.googleapis.com/v1/${local.kms_key}"
      cmek_enabled              = local.env.cmek_required
      secret_manager_project_id = local.project.id
      secret_ids                = {}
      audit_log_services        = []
      service_account_emails    = local.org.ci_service_accounts
    }

    identity = {
      terraform_sa_email         = null
      github_actions_sa_email    = null
      platform_sa_email          = null
      service_account_emails     = local.org.ci_service_accounts
      workload_identity_pool     = null
      workload_identity_provider = null
      github_repository_bindings = {}
    }

    monitoring = {
      log_sink_names        = []
      monitoring_alerts     = {}
      notification_channels = local.org.monitoring.platform_notification_channel_ids
      dashboard_id          = null
    }

    shared_services = {
      shared_bucket_name           = null
      shared_bucket_url            = null
      log_bucket_id                = null
      artifact_registry_repository = null
      monitoring_workspace         = null
    }

    artifacts = {
      artifact_registry_repository = null
      url                          = try(values(local.org.artifacts.repositories)[0], null)
    }
  }
}
