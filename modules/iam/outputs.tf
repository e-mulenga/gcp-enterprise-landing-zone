output "group_members" {
  description = "Group IAM members by role key."
  value       = local.group_members
}

output "ci_service_accounts" {
  description = "Pipeline service account emails by key."
  value       = { for k, sa in google_service_account.ci : k => sa.email }

  depends_on = [google_service_account_iam_member.ci_federation]
}

output "jit_entitlements" {
  description = "Privileged Access Manager entitlement names."
  value       = { for k, e in google_privileged_access_manager_entitlement.this : k => e.name }
}
