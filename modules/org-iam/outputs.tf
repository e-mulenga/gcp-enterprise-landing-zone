output "audit_log_services" {
  description = "Services with organization-wide Data Access audit logs."
  value       = sort(keys(google_organization_iam_audit_config.this))
}

output "default_roles_restricted" {
  description = "Whether the default project and billing account creator grants were replaced."
  value       = var.restrict_default_org_roles
}
