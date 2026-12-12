locals {
  owner_condition = var.github_owner_id == "" ? "assertion.repository_owner == '${var.github_owner}'" : "assertion.repository_owner == '${var.github_owner}' && assertion.repository_owner_id == '${var.github_owner_id}'"

  service_accounts = {
    terraform = { id = "sa-tf-${var.environment}", display = "Terraform (${var.environment})", roles = var.terraform_roles }
    github    = { id = "sa-gha-${var.environment}", display = "GitHub Actions (${var.environment})", roles = var.github_actions_roles }
    platform  = { id = "sa-platform-${var.environment}", display = "Platform engineering (${var.environment})", roles = var.platform_roles }
  }

  # Accept both user:you@example.com and you@example.com.
  platform_admins = toset([for v in var.platform_admin_members : strcontains(v, ":") ? v : "user:${v}"])

  role_bindings = merge([
    for k, sa in local.service_accounts : {
      for r in sa.roles : "${k}|${r}" => { account = k, role = r }
    }
  ]...)

  deploy_repositories = { for k, r in var.github_repositories : k => r if r.deploy }
}

resource "google_service_account" "this" {
  for_each = local.service_accounts

  project      = var.project_id
  account_id   = each.value.id
  display_name = each.value.display
}

resource "google_project_iam_member" "this" {
  for_each = local.role_bindings

  project = var.project_id
  role    = each.value.role
  member  = google_service_account.this[each.value.account].member
}

resource "google_iam_workload_identity_pool" "github" {
  project                   = var.project_id
  workload_identity_pool_id = "${var.name}-gh"
  display_name              = "GitHub ${var.environment}"
  description               = "GitHub Actions federation for ${var.environment}"
}

resource "google_iam_workload_identity_pool_provider" "github" {
  #checkov:skip=CKV_GCP_125:The condition restricts the provider to one GitHub owner. Repository access is enforced by the per-repository IAM bindings.

  project                            = var.project_id
  workload_identity_pool_id          = google_iam_workload_identity_pool.github.workload_identity_pool_id
  workload_identity_pool_provider_id = "github"
  display_name                       = "GitHub OIDC"

  attribute_mapping = {
    "google.subject"                   = "assertion.sub"
    "attribute.repository"             = "assertion.repository"
    "attribute.repository_owner"       = "assertion.repository_owner"
    "attribute.ref"                    = "assertion.ref"
    "attribute.repository_environment" = "has(assertion.environment) ? assertion.repository + ':' + assertion.environment : assertion.repository + ':none'"
  }

  attribute_condition = local.owner_condition

  oidc {
    issuer_uri = "https://token.actions.githubusercontent.com"
  }
}

# Every bound repository may act as the GitHub Actions service account.
resource "google_service_account_iam_member" "github_actions" {
  for_each = var.github_repositories

  service_account_id = google_service_account.this["github"].name
  role               = "roles/iam.workloadIdentityUser"
  member             = each.value.github_environment == null ? "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.github.name}/attribute.repository/${each.value.repository}" : "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.github.name}/attribute.repository_environment/${each.value.repository}:${each.value.github_environment}"
}

# Deploy repositories may also act as the Terraform service account.
resource "google_service_account_iam_member" "terraform" {
  for_each = local.deploy_repositories

  service_account_id = google_service_account.this["terraform"].name
  role               = "roles/iam.workloadIdentityUser"
  member             = each.value.github_environment == null ? "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.github.name}/attribute.repository/${each.value.repository}" : "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.github.name}/attribute.repository_environment/${each.value.repository}:${each.value.github_environment}"
}

resource "google_service_account_iam_member" "platform_admins" {
  for_each = local.platform_admins

  service_account_id = google_service_account.this["platform"].name
  role               = "roles/iam.serviceAccountTokenCreator"
  member             = each.value
}
