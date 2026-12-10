locals {
  key_ring_name = "${var.name_prefix}-kr${var.key_ring_suffix}"
  cmek_users    = local.use_cmek ? ["storage", "artifactregistry", "secretmanager"] : []

  use_cmek = var.kms_strategy == "customer-managed"
}

resource "google_kms_key_ring" "platform" {

  count = local.use_cmek ? 1 : 0

  name     = "platform"
  location = var.region
}
# KMS key ring and key are always created so the output contract is stable.
# Resources use them only when cmek_enabled is true (prod). Dev and test use Google-managed keys.
resource "google_kms_key_ring" "this" {
  count    = local.use_cmek ? 1 : 0
  name     = "${var.name_prefix}-shared"
  project  = var.project_id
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

resource "google_kms_crypto_key" "platform" {

  count = local.use_cmek ? 1 : 0

  name     = "platform-key"
  key_ring = google_kms_key_ring.platform[0].id

  rotation_period = "7776000s"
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
}
