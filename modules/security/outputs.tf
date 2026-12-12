output "kms_key_ring_id" {
  description = "Key ring ID."
  value       = local.use_cmek ? google_kms_key_ring.this[0].id : null
}

output "kms_key_id" {
  description = "Shared key ID. Waits for service agent grants so consumers can use it immediately."
  value       = local.use_cmek ? google_kms_crypto_key.shared[0].id : null
  depends_on  = [google_kms_crypto_key_iam_member.service_agents]
}

output "kms_key_self_link" {
  description = "Shared key self link (REST resource URL)."
  value       = local.use_cmek ? "https://cloudkms.googleapis.com/v1/${google_kms_crypto_key.shared[0].id}" : null
  depends_on  = [google_kms_crypto_key_iam_member.service_agents]
}

output "cmek_enabled" {
  description = "Whether resources use the shared key."
  value       = local.use_cmek
}

output "secret_manager_project_id" {
  description = "Project that holds the secrets."
  value       = var.project_id
}

output "secret_ids" {
  description = "Secret IDs keyed by short name."
  value       = { for k, s in google_secret_manager_secret.this : k => s.id }
}

output "cmek_services" {
  description = "Services that use the shared key."
  value       = local.cmek_users
}

output "kms" {
  description = "Key details. All values are null when Google-managed keys are used."
  value = {
    strategy      = var.kms_strategy
    key_id        = local.use_cmek ? google_kms_crypto_key.shared[0].id : null
    key_name      = local.use_cmek ? google_kms_crypto_key.shared[0].name : null
    key_ring_id   = local.use_cmek ? google_kms_key_ring.this[0].id : null
    key_self_link = local.use_cmek ? "https://cloudkms.googleapis.com/v1/${google_kms_crypto_key.shared[0].id}" : null
  }
}
