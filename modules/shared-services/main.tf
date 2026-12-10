locals {
  bucket_name = "${var.project_id}-${var.environment}-shared"
  kms_key     = var.cmek_enabled ? var.kms_key_id : null
}

resource "google_artifact_registry_repository" "docker" {
  project       = var.project_id
  location      = var.region
  repository_id = "${var.name}-docker"
  description   = "Container images for ${var.name}"
  format        = "DOCKER"
  mode          = "STANDARD_REPOSITORY"
  kms_key_name  = local.kms_key
  labels        = var.labels

  docker_config {
    immutable_tags = var.immutable_tags
  }

  cleanup_policy_dry_run = false

  cleanup_policies {
    id     = "delete-untagged"
    action = "DELETE"

    condition {
      tag_state  = "UNTAGGED"
      older_than = "${var.untagged_image_retention_days * 86400}s"
    }
  }
}

resource "google_storage_bucket" "shared" {
  #checkov:skip=CKV_GCP_62:Access logging for this bucket is covered by Data Access audit logs and the audit archive sink.
  #checkov:skip=CKV_GCP_78:Versioning is controlled by shared_bucket_versioning and is on by default.

  project                     = var.project_id
  name                        = local.bucket_name
  location                    = var.region
  storage_class               = "STANDARD"
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"
  force_destroy               = false
  labels                      = var.labels

  dynamic "encryption" {
    for_each = local.kms_key == null ? [] : [local.kms_key]
    content {
      default_kms_key_name = encryption.value
    }
  }

  versioning {
    enabled = var.shared_bucket_versioning
  }

  lifecycle_rule {
    action {
      type = "Delete"
    }
    condition {
      days_since_noncurrent_time = var.shared_bucket_noncurrent_days
      with_state                 = "ARCHIVED"
    }
  }

  lifecycle_rule {
    action {
      type = "AbortIncompleteMultipartUpload"
    }
    condition {
      age = 7
    }
  }
}

# Log bucket for the audit sink. It is not encrypted with CMEK because that setting cannot be changed later.
resource "google_logging_project_bucket_config" "logs" {
  project        = var.project_id
  location       = coalesce(var.log_bucket_location, var.region)
  bucket_id      = "${var.name}-logs"
  retention_days = var.log_retention_days
  description    = "Audit logs for ${var.name}"
}
