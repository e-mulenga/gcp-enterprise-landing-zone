output "group_emails" {
  description = "Group emails keyed by short name."
  value       = local.emails
}

output "group_ids" {
  description = "Group resource names keyed by short name."
  value       = { for k, g in google_cloud_identity_group.this : k => g.name }
}
