locals {
  base_apis = [
    "cloudresourcemanager.googleapis.com",
    "iam.googleapis.com",
    "logging.googleapis.com",
    "monitoring.googleapis.com",
    "serviceusage.googleapis.com",
  ]

  apis = setunion(
    local.base_apis,
    var.activate_apis,
    var.service_identities,
    length(var.quotas) > 0 ? ["cloudquotas.googleapis.com"] : [],
  )

  iam_pairs = merge([
    for member, roles in var.group_roles : {
      for role in roles : "${member}|${role}" => { member = member, role = role }
    }
  ]...)
}

resource "google_project" "this" {
  #checkov:skip=CKV2_GCP_5:Audit logging is configured once at organization level and inherited.

  project_id          = var.project_id
  name                = coalesce(var.name, var.project_id)
  folder_id           = var.folder_id
  billing_account     = var.billing_account
  labels              = merge(var.labels, { managed_by = "terraform" })
  auto_create_network = false
  deletion_policy     = var.deletion_policy
}

resource "google_project_service" "this" {
  for_each = local.apis

  project            = google_project.this.project_id
  service            = each.value
  disable_on_destroy = false
}

resource "google_project_service_identity" "this" {
  provider = google-beta
  for_each = var.service_identities

  project = google_project.this.project_id
  service = each.value

  depends_on = [google_project_service.this]
}

resource "google_project_iam_member" "this" {
  for_each = local.iam_pairs

  project = google_project.this.project_id
  role    = each.value.role
  member  = each.value.member

  depends_on = [google_project_service.this]
}

resource "google_resource_manager_lien" "this" {
  count = var.protect ? 1 : 0

  parent       = "projects/${google_project.this.number}"
  restrictions = ["resourcemanager.projects.delete"]
  origin       = "landing-zone"
  reason       = "Protected by the Landing Zone. Remove deliberately before deleting."
}

resource "google_monitoring_monitored_project" "this" {
  count = var.metrics_scope_project == null ? 0 : 1

  metrics_scope = var.metrics_scope_project
  name          = google_project.this.project_id

  depends_on = [google_project_service.this]
}

resource "google_compute_shared_vpc_service_project" "this" {
  count = var.attach_to_shared_vpc ? 1 : 0

  host_project    = var.shared_vpc_host_project
  service_project = google_project.this.project_id

  depends_on = [google_project_service.this]
}

resource "google_cloud_quotas_quota_preference" "this" {
  for_each = var.quotas

  parent        = "projects/${google_project.this.project_id}"
  name          = each.key
  service       = each.value.service
  quota_id      = each.value.quota_id
  dimensions    = each.value.dimensions
  contact_email = each.value.contact_email

  quota_config {
    preferred_value = each.value.preferred_value
  }

  depends_on = [google_project_service.this]
}
