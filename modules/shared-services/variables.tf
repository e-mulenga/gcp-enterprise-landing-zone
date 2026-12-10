variable "project_id" {
  type        = string
  description = "Project that hosts the shared services."
}

variable "name" {
  type        = string
  description = "Resource name prefix, for example citric-123456789012-org-dev."
}

variable "environment" {
  type        = string
  description = "Environment name."
}

variable "region" {
  type        = string
  description = "Primary region."
}

variable "labels" {
  type        = map(string)
  description = "Labels applied to supported resources."
  default     = {}
}

variable "kms_key_id" {
  type        = string
  description = "Key used for CMEK. Ignored when cmek_enabled is false."
  default     = null
}

variable "cmek_enabled" {
  type        = bool
  description = "Encrypt the bucket and repository with kms_key_id."
}

variable "log_bucket_location" {
  type        = string
  description = "Location of the log bucket. Null uses the primary region. Confirm the region supports log buckets."
  default     = null
}

variable "log_retention_days" {
  type        = number
  description = "Retention of the log bucket in days."
  default     = 30
}

variable "shared_bucket_versioning" {
  type        = bool
  description = "Keep object versions in the shared bucket."
  default     = true
}

variable "shared_bucket_noncurrent_days" {
  type        = number
  description = "Days before noncurrent object versions are deleted."
  default     = 30
}

variable "immutable_tags" {
  type        = bool
  description = "Prevent image tags in the repository from being overwritten."
  default     = false
}

variable "untagged_image_retention_days" {
  type        = number
  description = "Days before untagged images are deleted."
  default     = 14
}
