output "landing_zone" {
  description = "Environment contract consumed by downstream repositories."
  value = {
    schema_version = "1"
    environment    = var.environment
    regions        = local.regions
    labels         = local.labels

    host_project = {
      id     = module.host.project_id
      number = module.host.number
    }

    network = {
      id                   = module.network.network_id
      self_link            = module.network.network_self_link
      name                 = module.network.network_name
      subnets              = module.network.subnets
      firewall_policy_name = module.network.firewall_policy_name
      dns_zone_name        = module.network.private_zone_names["${var.environment}-internal"]
      dns_domain           = "${var.environment}.${var.org.hub.dns_domain}"
    }

    service_projects = {
      for k, m in module.service : k => {
        id                    = m.project_id
        number                = m.number
        subnets               = var.service_projects[k].subnets
        cloud_armor_policy_id = try(module.security.cloud_armor_policy_ids[k], null)
        snapshot_policy_id    = try(google_compute_resource_policy.snapshots[k].id, null)
      }
    }

    cmek_required     = local.cmek_required
    kms_key_ids       = { for k, id in var.org.kms_key_ids : k => id if local.cmek_required }
    service_perimeter = module.security.service_perimeter_name
  }

  depends_on = [
    google_kms_crypto_key_iam_member.service_agents,
    google_project_iam_member.gke_host_agent,
  ]
}
