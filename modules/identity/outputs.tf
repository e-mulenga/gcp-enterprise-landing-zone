output "terraform_sa_email" {
  description = "Terraform service account email."
  value       = google_service_account.this["terraform"].email
}

output "github_actions_sa_email" {
  description = "GitHub Actions service account email."
  value       = google_service_account.this["github"].email
}

output "platform_sa_email" {
  description = "Platform engineering service account email."
  value       = google_service_account.this["platform"].email
}

output "service_account_emails" {
  description = "Service account emails keyed by role."
  value       = { for k, sa in google_service_account.this : k => sa.email }
}

output "service_account_members" {
  description = "Service account IAM members keyed by role."
  value       = { for k, sa in google_service_account.this : k => sa.member }
}

output "workload_identity_pool" {
  description = "Workload Identity pool resource name."
  value       = google_iam_workload_identity_pool.github.name
}

output "workload_identity_provider" {
  description = "Provider resource name for google-github-actions/auth."
  value       = google_iam_workload_identity_pool_provider.github.name
}

output "github_repository_bindings" {
  description = "Repositories bound to the pool and what they may impersonate."
  value = {
    for k, r in var.github_repositories : k => {
      repository         = r.repository
      github_environment = r.github_environment
      service_accounts   = r.deploy ? ["github", "terraform"] : ["github"]
    }
  }
}
