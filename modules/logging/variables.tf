variable "org_id" {
  type        = string
  description = "Numeric organization ID."
}

variable "project_id" {
  type        = string
  description = "Central logging project."
}

variable "name_suffix" {
  type        = string
  description = "Suffix that makes bucket names globally unique."
}

variable "location" {
  type        = string
  description = "Primary region for logs."
}

variable "dr_location" {
  type        = string
  description = "Second region for the audit archive copy."
}

variable "labels" {
  type        = map(string)
  description = "Labels applied to logging resources."
  default     = {}
}

variable "retention_days" {
  type        = number
  description = "Retention of the searchable central log bucket."
  default     = 365

  validation {
    condition     = var.retention_days >= 30 && var.retention_days <= 3650
    error_message = "retention_days must be between 30 and 3650."
  }
}

variable "archive_retention_days" {
  type        = number
  description = "Minimum retention of archived audit logs."
  default     = 2555
}

variable "lock_archive_retention" {
  type        = bool
  description = "Irreversible. Locks the retention policy on the archive buckets."
  default     = false
}

variable "enable_log_analytics" {
  type        = bool
  description = "Enable Log Analytics on the central bucket."
  default     = true
}

variable "log_bucket_kms_key" {
  type        = string
  description = "Optional CMEK for the central log bucket. Cannot be removed once set."
  default     = null
}

variable "archive_kms_keys" {
  type = object({
    primary = string
    dr      = string
  })
  description = "CMEK for the two archive buckets."
}

variable "central_log_filter" {
  type        = string
  description = "Filter for the organization sink into the central bucket."
  default     = <<-EOT
    LOG_ID("cloudaudit.googleapis.com/activity") OR
    LOG_ID("cloudaudit.googleapis.com/system_event") OR
    LOG_ID("cloudaudit.googleapis.com/data_access") OR
    LOG_ID("cloudaudit.googleapis.com/policy") OR
    LOG_ID("cloudaudit.googleapis.com/access_transparency") OR
    LOG_ID("compute.googleapis.com/firewall") OR
    LOG_ID("compute.googleapis.com/vpc_flows") OR
    LOG_ID("compute.googleapis.com/nat_flows") OR
    LOG_ID("dns.googleapis.com/dns_queries") OR
    LOG_ID("ids.googleapis.com/threat") OR
    resource.type="http_load_balancer"
  EOT
}

variable "audit_log_filter" {
  type        = string
  description = "Filter for the long term archive sinks."
  default     = "LOG_ID(\"cloudaudit.googleapis.com/activity\") OR LOG_ID(\"cloudaudit.googleapis.com/system_event\") OR LOG_ID(\"cloudaudit.googleapis.com/data_access\") OR LOG_ID(\"cloudaudit.googleapis.com/policy\") OR LOG_ID(\"cloudaudit.googleapis.com/access_transparency\")"
}

variable "log_views" {
  type = map(object({
    filter  = string
    members = optional(list(string), [])
  }))
  description = "Scoped read access to the central bucket."
  default     = {}
}

variable "enable_linked_dataset" {
  type        = bool
  description = "Expose the central bucket to BigQuery through a linked dataset. Needs Log Analytics."
  default     = false
}

variable "siem_kms_key" {
  type        = string
  description = "Customer-managed key for the SIEM topic."
}

variable "enable_siem_topic" {
  type        = bool
  description = "Stream security logs to Pub/Sub for a SIEM or the security operations repository."
  default     = false
}
