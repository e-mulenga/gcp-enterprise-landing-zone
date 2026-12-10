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
  description = "Create the NAT dropped packets alert."
  default     = true
}

variable "nat_dropped_packets_threshold" {
  type        = number
  description = "Dropped packets per minute that trigger the NAT alert."
  default     = 10
}
