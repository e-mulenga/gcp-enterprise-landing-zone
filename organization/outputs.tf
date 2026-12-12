output "organization" {
  description = "Organization contract. Environment roots read it from remote state when use_organization is true."
  value = {
    schema_version  = "1"
    organization_id = var.org_id
    domain          = var.domain
    folders         = module.folders.ids
    projects        = module.projects.projects
    groups          = module.cloud_identity.group_emails

    governance = {
      policy_mode              = module.org_policies.policies.mode
      policies                 = module.org_policies.policies.policies
      audit_log_services       = module.iam.audit_log_services
      default_roles_restricted = module.iam.default_roles_restricted
    }

    billing = {
      budget_ids     = module.billing.budget_ids
      export_dataset = module.billing.export_dataset
    }
  }
}
