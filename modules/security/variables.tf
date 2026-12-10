variable "project_id" {
  type        = string
  description = "Project that hosts the security resources."
}

variable "name_prefix" {
  type        = string
  description = "Resource name prefix, for example citric-123456789012-org-dev."
}

variable "region" {
  type        = string
  description = "Primary region for the key ring and secrets."
}

variable "labels" {
  type        = map(string)
  description = "Labels applied to supported resources."
  default     = {}
}

variable "cmek_enabled" {
  type        = bool
  description = "Use the shared KMS key for Secret Manager, Artifact Registry and Cloud Storage. Prod only by default."
}

variable "key_rotation_period" {
  type        = string
  description = "Rotation period of the shared key in seconds."
  default     = "7776000s"
}

variable "key_ring_suffix" {
  type        = string
  description = "Optional suffix for the key ring name. Key rings cannot be deleted, so change it to redeploy after a destroy."
  default     = ""
}

variable "secret_names" {
  type        = list(string)
  description = "Secret containers to create. Values are never managed by Terraform."
  default     = []
}

variable "kms_strategy" {
  type = string

  validation {
    condition = contains(
      ["google-managed", "customer-managed"],
      var.kms_strategy
    )

    error_message = "Invalid KMS strategy."
  }
}
