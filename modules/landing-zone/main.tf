locals {
  name         = "${var.name_prefix}-${var.environment}"
  cmek_enabled = var.kms_strategy == "customer-managed"

  sanitized_cost_center = lower(replace(var.cost_center != "" ? var.cost_center : lookup(var.labels, "cost_center", ""), " ", "-"))
  sanitized_owner       = lower(replace(lookup(var.labels, "owner", ""), " ", "-"))

  # Label values allow lowercase letters, digits, hyphens and underscores only.
  sanitized_labels = { for k, v in { owner = local.sanitized_owner, cost_center = local.sanitized_cost_center } : k => v if v != "" }

  labels = merge(var.labels, local.sanitized_labels, {
    environment  = var.environment
    organization = var.organization
    managed_by   = "terraform"
    repository   = "gcp-enterprise-landing-zone"
  })
}

module "networking" {
  source = "../networking"

  project_id       = var.project_id
  name             = local.name
  region           = var.region
  dr_region        = var.dr_region
  public_cidr      = var.public_cidr
  private_cidr     = var.private_cidr
  dr_private_cidr  = var.dr_private_cidr
  enable_nat       = var.enable_nat
  public_web_ports = var.public_web_ports
}

module "security" {
  source = "../security"

  project_id      = var.project_id
  name_prefix     = local.name
  region          = var.region
  labels          = local.labels
  cmek_enabled    = local.cmek_enabled
  kms_strategy    = var.kms_strategy
  key_ring_suffix = var.key_ring_suffix
  secret_names    = var.secret_names
}

module "identity" {
  source = "../identity"

  project_id             = var.project_id
  name                   = local.name
  environment            = var.environment
  github_owner           = var.github_owner
  github_owner_id        = var.github_owner_id
  github_repositories    = var.github_repositories
  platform_admin_members = var.platform_admin_members
}

module "shared_services" {
  source = "../shared-services"

  project_id          = var.project_id
  name                = local.name
  environment         = var.environment
  region              = var.region
  labels              = local.labels
  cmek_enabled        = local.cmek_enabled
  kms_key_id          = module.security.kms_key_id
  log_bucket_location = var.log_bucket_location
  log_retention_days  = var.log_retention_days
}

module "monitoring" {
  source = "../monitoring"

  project_id          = var.project_id
  name_prefix         = local.name
  environment         = var.environment
  labels              = local.labels
  notification_emails = var.notification_emails
  log_bucket_id       = module.shared_services.log_bucket_id
  log_bucket_location = coalesce(var.log_bucket_location, var.region)
  archive_bucket_name = module.shared_services.shared_bucket_name
  nat_enabled         = var.enable_nat || var.enable_shared_alerts

  enable_shared_alerts     = var.enable_shared_alerts
  enable_federation_alerts = var.enable_federation_alerts
  federation_sa_prefix     = var.federation_sa_prefix
}

# The GitHub Actions service account can publish to the shared bucket and read state for downstream repositories.
resource "google_storage_bucket_iam_member" "gha_shared_bucket" {
  bucket = module.shared_services.shared_bucket_name
  role   = "roles/storage.objectUser"
  member = "serviceAccount:${module.identity.github_actions_sa_email}"
}

resource "google_storage_bucket_iam_member" "gha_state_reader" {
  bucket = var.state_bucket
  role   = "roles/storage.objectViewer"
  member = "serviceAccount:${module.identity.github_actions_sa_email}"
}
