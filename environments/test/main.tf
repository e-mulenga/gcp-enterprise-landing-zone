module "landing_zone" {
  source = "../../modules/landing-zone"

  project_id         = data.terraform_remote_state.bootstrap.outputs.foundation.project_id
  project_number     = data.terraform_remote_state.bootstrap.outputs.foundation.project_number
  state_bucket       = data.terraform_remote_state.bootstrap.outputs.foundation.state_bucket
  audit_log_services = data.terraform_remote_state.bootstrap.outputs.foundation.audit_log_services
  environment        = "test"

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
  cmek_enabled           = var.cmek_enabled
  secret_names           = var.secret_names
  key_ring_suffix        = var.key_ring_suffix
  github_owner           = var.github_owner
  github_owner_id        = var.github_owner_id
  github_repositories    = var.github_repositories
  platform_admin_members = var.platform_admin_members
  notification_emails    = var.notification_emails
  log_bucket_location    = var.log_bucket_location
  log_retention_days     = var.log_retention_days
}
