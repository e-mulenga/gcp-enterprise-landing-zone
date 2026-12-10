locals {
  state_bucket = coalesce(var.state_bucket_name, "${var.project_id}-tfstate")
}

data "google_project" "this" {
  project_id = var.project_id
}

resource "google_project_service" "this" {
  for_each = toset(var.enabled_apis)

  project            = var.project_id
  service            = each.value
  disable_on_destroy = false
}

# Holds the state of bootstrap and of every environment.
resource "google_storage_bucket" "state" {
  #checkov:skip=CKV_GCP_62:Access logging for the state bucket is covered by Cloud Audit Logs.
  #checkov:skip=CKV_GCP_78:Versioning is enabled below.

  project                     = var.project_id
  name                        = local.state_bucket
  location                    = var.state_bucket_location
  storage_class               = "STANDARD"
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"
  force_destroy               = false
  labels                      = merge(var.labels, { managed_by = "terraform", repository = "gcp-enterprise-landing-zone" })

  versioning {
    enabled = true
  }

  lifecycle_rule {
    action {
      type = "Delete"
    }
    condition {
      days_since_noncurrent_time = 90
      with_state                 = "ARCHIVED"
    }
  }

  depends_on = [google_project_service.this]
}

resource "google_storage_bucket_iam_member" "state_readers" {
  for_each = toset(var.state_reader_members)

  bucket = google_storage_bucket.state.name
  role   = "roles/storage.objectViewer"
  member = each.value
}

# Admin Activity logs are always on. These add Data Access logs for the security services.
resource "google_project_iam_audit_config" "this" {
  for_each = toset(var.audit_log_services)

  project = var.project_id
  service = each.value

  audit_log_config {
    log_type = "ADMIN_READ"
  }
  audit_log_config {
    log_type = "DATA_READ"
  }
  audit_log_config {
    log_type = "DATA_WRITE"
  }

  depends_on = [google_project_service.this]
}
