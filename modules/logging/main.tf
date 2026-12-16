resource "google_logging_organization_settings" "this" {
  organization     = var.org_id
  storage_location = var.location
}

resource "google_logging_project_bucket_config" "central" {
  project          = var.project_id
  location         = var.location
  bucket_id        = "org-logs"
  description      = "Organization-wide audit, security and network logs."
  retention_days   = var.retention_days
  enable_analytics = var.enable_log_analytics

  dynamic "cmek_settings" {
    for_each = var.log_bucket_kms_key == null ? [] : [var.log_bucket_kms_key]
    content {
      kms_key_name = cmek_settings.value
    }
  }
}

resource "google_logging_organization_sink" "central" {
  org_id           = var.org_id
  name             = "lz-central-logs"
  description      = "Routes logs from every folder and project to the central bucket."
  destination      = "logging.googleapis.com/${google_logging_project_bucket_config.central.id}"
  filter           = var.central_log_filter
  include_children = true
}

resource "google_project_iam_member" "central_writer" {
  project = var.project_id
  role    = "roles/logging.bucketWriter"
  member  = google_logging_organization_sink.central.writer_identity

  condition {
    title      = "central-log-bucket-only"
    expression = "resource.name == \"${google_logging_project_bucket_config.central.id}\""
  }
}

resource "google_logging_log_view" "this" {
  for_each = var.log_views

  name     = each.key
  bucket   = google_logging_project_bucket_config.central.id
  location = var.location
  parent   = "projects/${var.project_id}"
  filter   = each.value.filter
}

resource "google_logging_log_view_iam_member" "this" {
  for_each = merge([
    for view, cfg in var.log_views : {
      for member in cfg.members : "${view}|${member}" => { view = view, member = member }
    }
  ]...)

  parent   = "projects/${var.project_id}"
  location = var.location
  bucket   = google_logging_project_bucket_config.central.bucket_id
  name     = google_logging_log_view.this[each.value.view].name
  role     = "roles/logging.viewAccessor"
  member   = each.value.member
}

resource "google_logging_linked_dataset" "this" {
  count = var.enable_linked_dataset && var.enable_log_analytics ? 1 : 0

  link_id  = "org_logs"
  bucket   = google_logging_project_bucket_config.central.id
  parent   = "projects/${var.project_id}"
  location = var.location
}
