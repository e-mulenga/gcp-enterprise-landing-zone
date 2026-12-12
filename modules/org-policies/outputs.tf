output "policies" {
  description = "Applied policies as <scope>|<constraint>, and whether they are dry runs."
  value = {
    mode     = var.dry_run ? "dry-run" : "enforced"
    policies = sort(keys(google_org_policy_policy.this))
  }
}
