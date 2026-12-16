data "google_storage_project_service_account" "this" {
  for_each = toset(["logging", "cicd"])

  project = module.projects[each.value].project_id
}

data "google_logging_project_cmek_settings" "this" {
  count = var.log_bucket_cmek_enabled ? 1 : 0

  project = module.projects["logging"].project_id
}

# Log buckets in new Production projects are encrypted with the central logging key.
data "google_logging_folder_settings" "prod" {
  folder = trimprefix(module.folders.ids["prod"], "folders/")
}

resource "google_logging_folder_settings" "prod" {
  folder           = trimprefix(module.folders.ids["prod"], "folders/")
  storage_location = var.primary_region
  kms_key_name     = module.security.kms_key_ids["primary/logging"]
}

locals {
  artifact_agent = module.projects["cicd"].service_agents["artifactregistry.googleapis.com"]

  kms_users = merge(
    {
      for alias in keys(local.regions) : "logging-storage-${alias}" => {
        key = "storage", region = alias, member = data.google_storage_project_service_account.this["logging"].member
      }
    },
    {
      for alias in keys(local.regions) : "cicd-storage-${alias}" => {
        key = "storage", region = alias, member = data.google_storage_project_service_account.this["cicd"].member
      }
    },
    {
      for alias in keys(local.regions) : "artifacts-${alias}" => {
        key = "artifact-registry", region = alias, member = local.artifact_agent
      }
    },
    {
      for alias in keys(local.regions) : "secrets-${alias}" => {
        key = "secrets", region = alias, member = module.projects["secops"].service_agents["secretmanager.googleapis.com"]
      }
    },
    {
      logs-prod-folder = {
        key = "logging", region = "primary", member = "serviceAccount:${data.google_logging_folder_settings.prod.kms_service_account_id}"
      }
      pubsub-logging = {
        key = "pubsub", region = "primary", member = module.projects["logging"].service_agents["pubsub.googleapis.com"]
      }
      pubsub-secops = {
        key = "pubsub", region = "primary", member = module.projects["secops"].service_agents["pubsub.googleapis.com"]
      }
    },
    var.log_bucket_cmek_enabled ? {
      log-bucket = {
        key = "logging", region = "primary", member = "serviceAccount:${data.google_logging_project_cmek_settings.this[0].service_account_id}"
      }
    } : {},
  )
}

module "security" {
  source = "../../modules/security"

  labels = merge(var.labels, { environment = "shared" })

  kms = {
    project_id       = module.projects["kms"].project_id
    regions          = local.regions
    protection_level = var.kms_protection_level
    keys = [
      "artifact-registry",
      "bigquery",
      "compute-disk",
      "gke-secrets",
      "logging",
      "pubsub",
      "secrets",
      "storage",
    ]
  }
  kms_users = local.kms_users

  secrets = {
    project_id   = module.projects["secops"].project_id
    names        = var.shared_secrets
    kms_key_name = "secrets"
  }

  scc_notifications = var.enable_scc_notifications ? {
    org_id       = var.org_id
    project_id   = module.projects["secops"].project_id
    region       = var.primary_region
    kms_key_name = "pubsub"
  } : null

  scc_premium = var.scc_premium_enabled ? { org_id = var.org_id } : null

  dlp = {
    project_id = module.projects["secops"].project_id
    location   = var.primary_region
    info_types = var.dlp_info_types
  }

  access_policy = {
    org_id             = var.org_id
    existing_id        = var.existing_access_policy_id
    trusted_members    = var.trusted_access.members
    trusted_ip_ranges  = var.trusted_access.ip_ranges
    trusted_region_ids = var.trusted_access.region_ids
  }

  depends_on = [module.organization]
}
