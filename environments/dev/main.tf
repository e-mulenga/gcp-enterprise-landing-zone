# In organization mode the environment project, its hierarchy and governance come from the
# organization layer. Otherwise everything deploys into var.project_id.
data "terraform_remote_state" "organization" {
  count = var.use_organization ? 1 : 0

  backend = "gcs"

  config = {
    bucket = var.state_bucket
    prefix = "gcp-enterprise-landing-zone/organization"
  }
}

# ---------------------------------------------------------
# Bootstrap Foundation
# ---------------------------------------------------------

data "terraform_remote_state" "bootstrap" {
  backend = "gcs"

  config = {
    bucket = var.state_bucket
    prefix = "gcp-enterprise-landing-zone/bootstrap"
  }
}

locals {
  organization = one(data.terraform_remote_state.organization[*].outputs.organization)

  project_id         = local.organization == null ? var.project_id : local.organization.projects["dev"].id
  project_number     = local.organization == null ? var.project_number : local.organization.projects["dev"].number
  audit_log_services = (local.organization == null ? data.terraform_remote_state.bootstrap.outputs.foundation.audit_log_services : local.organization.governance.audit_log_services)

  governance = local.organization == null ? null : {
    organization_id          = local.organization.organization_id
    domain                   = local.organization.domain
    folder_id                = local.organization.folders["dev"]
    groups                   = local.organization.groups
    policy_mode              = local.organization.governance.policy_mode
    default_roles_restricted = local.organization.governance.default_roles_restricted
    budget_id                = local.organization.billing.budget_ids["dev"]
    billing_export_dataset   = local.organization.billing.export_dataset
  }
}

module "landing_zone" {
  source = "../../modules/landing-zone"

  project_id         = local.project_id
  project_number     = local.project_number
  state_bucket       = var.state_bucket
  audit_log_services = local.audit_log_services
  governance         = local.governance
  environment        = "dev"

  name_prefix            = var.name_prefix
  organization           = var.organization
  region                 = var.region
  dr_region              = var.dr_region
  labels                 = var.labels
  public_cidr            = var.public_cidr
  private_cidr           = var.private_cidr
  dr_private_cidr        = var.dr_private_cidr
  enable_nat             = var.enable_nat
  public_web_ports       = var.public_web_ports
  secret_names           = var.secret_names
  key_ring_suffix        = var.key_ring_suffix
  kms_strategy           = var.kms_strategy
  github_owner           = var.github_owner
  github_owner_id        = var.github_owner_id
  github_repositories    = var.github_repositories
  platform_admin_members = var.platform_admin_members
  notification_emails    = var.notification_emails

  enable_shared_alerts     = var.enable_shared_alerts
  enable_federation_alerts = var.enable_federation_alerts
  federation_sa_prefix     = var.federation_sa_prefix
  log_bucket_location      = var.log_bucket_location
  log_retention_days       = var.log_retention_days

}
