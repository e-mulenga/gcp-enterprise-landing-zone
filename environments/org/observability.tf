module "logging" {
  source = "../../modules/logging"

  org_id                 = var.org_id
  project_id             = module.projects["logging"].project_id
  name_suffix            = "${var.prefix}-${var.project_suffix}"
  location               = var.primary_region
  dr_location            = var.dr_region
  labels                 = merge(var.labels, { environment = "shared" })
  retention_days         = var.log_retention_days
  archive_retention_days = var.archive_retention_days
  lock_archive_retention = var.lock_archive_retention
  enable_log_analytics   = var.enable_log_analytics
  enable_linked_dataset  = var.enable_linked_dataset
  enable_siem_topic      = var.enable_siem_topic
  siem_kms_key           = module.security.kms_key_ids["primary/pubsub"]
  log_bucket_kms_key     = var.log_bucket_cmek_enabled ? module.security.kms_key_ids["primary/logging"] : null

  archive_kms_keys = {
    primary = module.security.kms_key_ids["primary/storage"]
    dr      = module.security.kms_key_ids["dr/storage"]
  }

  log_views = {
    production = {
      filter  = "source(\"${module.folders.ids["prod"]}\")"
      members = [module.iam.group_members["security_admins"]]
    }
    development = {
      filter  = "source(\"${module.folders.ids["dev"]}\")"
      members = [module.iam.group_members["developers"]]
    }
  }
}

module "monitoring" {
  source = "../../modules/monitoring"

  monitoring_project_id = module.projects["monitoring"].project_id
  logging_project_id    = module.projects["logging"].project_id
  central_bucket_id     = module.logging.central_bucket_id
  alert_emails          = var.alert_emails
  break_glass_users     = var.break_glass_users
  labels                = merge(var.labels, { environment = "shared" })

  monitored_projects = {
    for k in keys(local.shared_projects) : k => module.projects[k].project_id if k != "monitoring"
  }
}
