variable "project_id" {
  type        = string
  description = "Project that hosts monitoring and logging."
}

variable "name_prefix" {
  type        = string
  description = "Resource name prefix, for example citric-123456789012-org-dev."
}

variable "environment" {
  type        = string
  description = "Environment name."
}

variable "labels" {
  type        = map(string)
  description = "User labels for alert policies."
  default     = {}
}

variable "notification_emails" {
  type        = map(string)
  description = "Email notification channels keyed by short name. Placeholders such as ops@example.com are valid. Empty creates alerts without channels."
  default     = {}
}

variable "log_bucket_id" {
  type        = string
  description = "ID of the log bucket that receives audit logs."
}

variable "log_bucket_location" {
  type        = string
  description = "Location of the log bucket that receives audit logs."
}

variable "archive_bucket_name" {
  type        = string
  description = "Bucket that receives the audit archive."
}

variable "nat_enabled" {
  type        = bool
  description = "Create the NAT dropped packets alert. It watches every Cloud NAT gateway in the project, including ones created by other repositories."
  default     = true
}

variable "nat_dropped_packets_threshold" {
  type        = number
  description = "Dropped packets per minute that trigger the NAT alert."
  default     = 10
}

variable "enable_shared_alerts" {
  type        = bool
  description = "Shared alert catalogue for workloads (GKE container errors). Other repositories read it from the outputs and create no alert policies."
  default     = true
}

variable "enable_federation_alerts" {
  type        = bool
  description = "Alerts for failed token exchanges and denied impersonation (cross-cloud trust federation)."
  default     = true
}

variable "federation_sa_prefix" {
  type        = string
  description = "Prefix of the service accounts created by the trust federation repository (<prefix>-<role>)."
  default     = "xc"
}
