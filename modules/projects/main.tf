locals {
  project_apis = merge([
    for k, p in var.projects : {
      for api in var.apis : "${k}|${api}" => { project = k, api = api }
    }
  ]...)
}

# Projects get no default network, so the only networks are the ones this repository creates.
resource "google_project" "this" {
  #checkov:skip=CKV2_GCP_5:Data Access audit logs are set once for the whole organization in modules/org-iam, limited to the security services to control log cost. Admin Activity logs are always on.

  for_each = var.projects

  project_id          = each.value.project_id
  name                = each.value.name
  folder_id           = each.value.folder_id
  billing_account     = var.billing_account
  auto_create_network = false
  deletion_policy     = var.deletion_policy
  labels              = merge(var.labels, each.value.labels)
}

resource "google_project_service" "this" {
  for_each = local.project_apis

  project            = google_project.this[each.value.project].project_id
  service            = each.value.api
  disable_on_destroy = false
}
