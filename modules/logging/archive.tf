locals {
  archives = {
    primary = { location = var.location, kms_key = var.archive_kms_keys.primary }
    dr      = { location = var.dr_location, kms_key = var.archive_kms_keys.dr }
  }
}

resource "google_storage_bucket" "archive" {
  #checkov:skip=CKV_GCP_62:Access is recorded by Cloud Audit Logs.
  #checkov:skip=CKV_GCP_78:A retention policy protects objects; Cloud Storage does not allow it together with versioning.

  for_each = local.archives

  project                     = var.project_id
  name                        = "audit-archive-${each.value.location}-${var.name_suffix}"
  location                    = each.value.location
  storage_class               = "STANDARD"
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"
  force_destroy               = false
  labels                      = var.labels

  encryption {
    default_kms_key_name = each.value.kms_key
  }

  retention_policy {
    retention_period = tostring(var.archive_retention_days * 86400)
    is_locked        = var.lock_archive_retention
  }

  lifecycle_rule {
    condition {
      age = 90
    }
    action {
      type          = "SetStorageClass"
      storage_class = "COLDLINE"
    }
  }

  lifecycle_rule {
    condition {
      age = 365
    }
    action {
      type          = "SetStorageClass"
      storage_class = "ARCHIVE"
    }
  }

  lifecycle_rule {
    condition {
      age = var.archive_retention_days + 1
    }
    action {
      type = "Delete"
    }
  }
}

# Two independent sinks give a second regional copy without a replication job.
resource "google_logging_organization_sink" "archive" {
  #checkov:skip=CKV2_GCP_4:Bucket Lock is irreversible, so it is opt-in through lock_archive_retention.

  for_each = local.archives

  org_id           = var.org_id
  name             = "lz-audit-archive-${each.key}"
  destination      = "storage.googleapis.com/${google_storage_bucket.archive[each.key].name}"
  filter           = var.audit_log_filter
  include_children = true
}

resource "google_storage_bucket_iam_member" "archive_writer" {
  for_each = local.archives

  bucket = google_storage_bucket.archive[each.key].name
  role   = "roles/storage.objectCreator"
  member = google_logging_organization_sink.archive[each.key].writer_identity
}

resource "google_pubsub_topic" "siem" {
  count = var.enable_siem_topic ? 1 : 0

  project      = var.project_id
  name         = "org-security-logs"
  kms_key_name = var.siem_kms_key
  labels       = var.labels

  message_storage_policy {
    allowed_persistence_regions = [var.location]
  }
}

resource "google_logging_organization_sink" "siem" {
  count = var.enable_siem_topic ? 1 : 0

  org_id           = var.org_id
  name             = "lz-siem-stream"
  destination      = "pubsub.googleapis.com/${google_pubsub_topic.siem[0].id}"
  filter           = var.audit_log_filter
  include_children = true
}

resource "google_pubsub_topic_iam_member" "siem_writer" {
  count = var.enable_siem_topic ? 1 : 0

  project = var.project_id
  topic   = google_pubsub_topic.siem[0].name
  role    = "roles/pubsub.publisher"
  member  = google_logging_organization_sink.siem[0].writer_identity
}
