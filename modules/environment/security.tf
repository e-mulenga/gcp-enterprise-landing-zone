module "security" {
  source = "../security"

  labels = local.labels

  cloud_armor_projects = {
    for k, sp in var.service_projects : k => module.service[k].project_id if sp.cloud_armor
  }
  cloud_armor_preview = var.environment != "prod"

  service_perimeter = var.vpc_service_controls.enabled ? {
    access_policy_id    = var.org.access_policy_id
    name                = "lz_${var.environment}"
    project_numbers     = concat([module.host.number], [for k in sort(keys(var.service_projects)) : module.service[k].number])
    restricted_services = var.vpc_service_controls.restricted_services
    access_levels       = var.vpc_service_controls.access_levels
    enforced            = var.vpc_service_controls.enforced
    egress_projects     = [var.org.projects.kms.number, var.org.projects.logging.number]
    egress_identities   = distinct([for k in sort(keys(local.cmek_members)) : local.cmek_members[k]])
  } : null
}
