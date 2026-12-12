locals {
  use_cmek   = var.kms_strategy == "customer-managed"
  cmek_users = local.use_cmek ? ["storage", "artifactregistry", "secretmanager"] : []
  # Keeps the existing name so deployed environments do not replace their key ring.
  key_ring = "${var.name_prefix}-shared${var.key_ring_suffix}"
}

# Google-managed keys (dev and test) create no key resources.
# Customer-managed keys (prod, required for compliance) create one key ring and one shared key.
resource "google_kms_key_ring" "this" {
  count = local.use_cmek ? 1 : 0

  project  = var.project_id
  name     = local.key_ring
  location = var.region
}

resource "google_kms_crypto_key" "shared" {
  #checkov:skip=CKV_GCP_82:Cloud KMS never deletes keys immediately. Destroying removes the Terraform resource and key versions are scheduled for destruction. Blocking destroy would stop teardown of this learning environment.

  count           = local.use_cmek ? 1 : 0
  name            = "${var.name_prefix}-shared"
  key_ring        = google_kms_key_ring.this[0].id
  rotation_period = var.key_rotation_period
  purpose         = "ENCRYPT_DECRYPT"
  labels          = var.labels

  version_template {
    algorithm        = "GOOGLE_SYMMETRIC_ENCRYPTION"
    protection_level = "SOFTWARE"
  }
}

data "google_storage_project_service_account" "gcs" {
  project = var.project_id
}

resource "google_project_service_identity" "artifact_registry" {
  provider = google-beta

  project = var.project_id
  service = "artifactregistry.googleapis.com"
}

resource "google_project_service_identity" "secret_manager" {
  provider = google-beta

  project = var.project_id
  service = "secretmanager.googleapis.com"
}

resource "google_kms_crypto_key_iam_member" "service_agents" {
  for_each = local.use_cmek ? {
    storage          = data.google_storage_project_service_account.gcs.member
    artifactregistry = google_project_service_identity.artifact_registry.member
    secretmanager    = google_project_service_identity.secret_manager.member
  } : {}

  crypto_key_id = google_kms_crypto_key.shared[0].id
  role          = "roles/cloudkms.cryptoKeyEncrypterDecrypter"
  member        = each.value
}

resource "google_secret_manager_secret" "this" {
  for_each = toset(var.secret_names)

  project   = var.project_id
  secret_id = "${var.name_prefix}-${each.value}"
  labels    = var.labels

  replication {
    user_managed {
      replicas {
        location = var.region

        dynamic "customer_managed_encryption" {
          for_each = local.use_cmek ? [1] : []
          content {
            kms_key_name = google_kms_crypto_key.shared[0].id
          }
        }
      }
    }
  }

  depends_on = [google_kms_crypto_key_iam_member.service_agents]
}

# The earlier second key ring and key were unused. Dropping them from state leaves the real resources untouched.
removed {
  from = google_kms_crypto_key.platform

  lifecycle {
    destroy = false
  }
}

removed {
  from = google_kms_key_ring.platform

  lifecycle {
    destroy = false
  }
}
