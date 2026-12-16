output "Outputs" {
  description = "Landing zone contract. Downstream repositories read it from remote state. The shape matches the enterprise landing zone adapter."
  value = {
    landing_zone = {
      schema_version = "1"
      tier           = var.governance == null ? "lite" : "enterprise"
      project_id     = var.project_id
      project_number = var.project_number
      environment    = var.environment
      naming = {
        prefix       = var.name_prefix
        name         = local.name
        project_name = local.name
        organization = var.organization
      }
      regions = {
        primary = var.region
        dr      = var.dr_region

        allowed = [
          var.region,
          var.dr_region
        ]
      }
      labels = local.labels
      state = {
        bucket = var.state_bucket
        prefix = "gcp-enterprise-landing-zone/${var.environment}"
      }
    }

    networking = {
      vpc_id               = module.networking.vpc_id
      vpc_name             = module.networking.vpc_name
      vpc_self_link        = module.networking.vpc_self_link
      subnet_ids           = module.networking.subnet_ids
      subnet_names         = module.networking.subnet_names
      private_subnet_names = module.networking.private_subnet_names
      public_subnet_names  = module.networking.public_subnet_names
      subnets              = module.networking.subnets
      router_name          = module.networking.router_name
      nat_name             = module.networking.nat_name
    }

    security = {
      kms_key_ring_id           = module.security.kms_key_ring_id
      kms_key_id                = module.security.kms_key_id
      kms_key_self_link         = module.security.kms_key_self_link
      cmek_enabled              = module.security.cmek_enabled
      secret_manager_project_id = module.security.secret_manager_project_id
      secret_ids                = module.security.secret_ids
      audit_log_services        = var.audit_log_services
      service_account_emails    = module.identity.service_account_emails
    }

    identity = {
      terraform_sa_email         = module.identity.terraform_sa_email
      github_actions_sa_email    = module.identity.github_actions_sa_email
      platform_sa_email          = module.identity.platform_sa_email
      service_account_emails     = module.identity.service_account_emails
      workload_identity_pool     = module.identity.workload_identity_pool
      workload_identity_provider = module.identity.workload_identity_provider
      github_repository_bindings = module.identity.github_repository_bindings

      github = {
        workload_identity_pool     = module.identity.workload_identity_pool
        workload_identity_provider = module.identity.workload_identity_provider
        repositories               = module.identity.github_repository_bindings
      }
    }

    monitoring = {
      log_sink_names        = module.monitoring.log_sink_names
      monitoring_alerts     = module.monitoring.monitoring_alerts
      notification_channels = module.monitoring.notification_channels
      alert_catalogue       = module.monitoring.alert_catalogue
      alert_inventory       = module.monitoring.alert_inventory
      federation_sa_prefix  = module.monitoring.federation_sa_prefix
      dashboard_id          = module.monitoring.dashboard_id
    }

    shared_services = {
      shared_bucket_name           = module.shared_services.shared_bucket_name
      shared_bucket_url            = module.shared_services.shared_bucket_url
      log_bucket_id                = module.shared_services.log_bucket_id
      artifact_registry_repository = module.shared_services.artifact_registry_repository
      monitoring_workspace         = module.shared_services.monitoring_workspace
    }

    # Additive section. Null in single project mode.
    governance = var.governance

    artifacts = {
      artifact_registry_repository = module.shared_services.artifact_registry_repository.name
      url                          = module.shared_services.artifact_registry_repository.url
    }
  }
}
