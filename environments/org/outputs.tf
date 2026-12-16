# The Landing Zone contract. Additive changes keep schema_version; breaking changes raise it.
output "landing_zone" {
  description = "Organization contract consumed by environment roots and downstream repositories."
  value = {
    schema_version = "1"
    org_id         = var.org_id
    regions        = local.regions
    folders        = module.folders.ids
    tag_value_ids  = module.organization.tag_value_ids
    groups         = module.iam.group_members

    projects = {
      for k, m in module.projects : k => { id = m.project_id, number = m.number }
    }

    hub = {
      project_id        = module.hub_network.host_project_id
      network_id        = module.hub_network.network_id
      network_self_link = module.hub_network.network_self_link
      network_name      = module.hub_network.network_name
      subnets           = module.hub_network.subnets
      address_space     = var.hub_network.address_space
      dns_domain        = var.dns_domain
      dns_zone_name     = module.hub_network.private_zone_names["hub-internal"]
    }

    kms_key_ids         = module.security.kms_key_ids
    ci_service_accounts = module.iam.ci_service_accounts
    access_policy_id    = module.security.access_policy_id
    access_level_ids    = module.security.access_level_ids

    security = {
      scc_topic_id            = module.security.scc_topic_id
      dlp_inspect_template_id = module.security.dlp_inspect_template_id
      secret_ids              = module.security.secret_ids
    }

    logging = {
      project_id        = module.projects["logging"].project_id
      central_bucket_id = module.logging.central_bucket_id
      archive_buckets   = module.logging.archive_buckets
      siem_topic_id     = module.logging.siem_topic_id
      log_view_ids      = module.logging.log_views
    }

    monitoring = {
      project_id                        = module.projects["monitoring"].project_id
      platform_notification_channel_ids = module.monitoring.platform_notification_channel_ids
      security_notification_channel_ids = module.monitoring.security_notification_channel_ids
    }

    artifacts = {
      repositories     = module.shared_services.repositories
      dockerhub_mirror = module.shared_services.dockerhub_mirror
      build_buckets    = module.shared_services.build_artifact_buckets
    }

    finops = {
      billing_export_dataset_id = module.billing.export_dataset_id
      budget_topic_id           = module.billing.budget_topic_id
    }
  }

  # Environment pipelines must hold their grants before they read the contract.
  depends_on = [
    google_folder_iam_member.env_pipeline,
    google_organization_iam_member.env_pipeline,
    google_project_iam_member.env_pipeline,
  ]
}
