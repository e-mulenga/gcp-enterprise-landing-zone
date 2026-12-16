locals {
  # A repository with a GitHub environment is bound to that environment only.
  ci_principals = {
    for name, ci in var.ci_identities : name => ci.github_environment == null ? (
      "principalSet://iam.googleapis.com/${var.workload_identity_pool_name}/attribute.repository/${var.github_owner}/${ci.repository}"
      ) : (
      "principalSet://iam.googleapis.com/${var.workload_identity_pool_name}/attribute.repository_environment/${var.github_owner}/${ci.repository}:${ci.github_environment}"
    )
  }

  ci_org_pairs = merge([
    for name, ci in var.ci_identities : {
      for role in ci.organization_roles : "${name}|${role}" => { name = name, role = role }
    }
  ]...)
}

resource "google_service_account" "ci" {
  for_each = var.ci_identities

  project      = var.ci_project_id
  account_id   = "sa-${each.key}"
  display_name = "Pipeline: ${each.value.repository}"
  description  = "Used by GitHub Actions through Workload Identity Federation. No keys."
}

resource "google_service_account_iam_member" "ci_federation" {
  for_each = var.ci_identities

  service_account_id = google_service_account.ci[each.key].name
  role               = "roles/iam.workloadIdentityUser"
  member             = local.ci_principals[each.key]
}

resource "google_project_iam_member" "ci_quota" {
  for_each = var.ci_identities

  project = var.ci_project_id
  role    = "roles/serviceusage.serviceUsageConsumer"
  member  = "serviceAccount:${google_service_account.ci[each.key].email}"
}

resource "google_organization_iam_member" "ci" {
  for_each = local.ci_org_pairs

  org_id = var.org_id
  role   = each.value.role
  member = "serviceAccount:${google_service_account.ci[each.value.name].email}"
}
