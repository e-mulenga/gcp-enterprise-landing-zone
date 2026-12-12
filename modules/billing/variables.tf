variable "billing_account" {
  type        = string
  description = "Billing account ID."
}

variable "project_id" {
  type        = string
  description = "Project that holds the export dataset and the alert email channels."
}

variable "name_prefix" {
  type        = string
  description = "Prefix for budget names."
}

variable "export_location" {
  type        = string
  description = "BigQuery location for the billing export. africa-south1 is not supported."

  validation {
    condition     = var.export_location != "africa-south1"
    error_message = "Cloud Billing export does not support africa-south1. Use europe-west1, EU or US."
  }
}

variable "export_viewers" {
  type        = list(string)
  description = "Members who may read the billing export, for example group:gcp-finops-viewers@example.com."
  default     = []
}

variable "budgets" {
  type = map(object({
    amount           = number
    project_numbers  = optional(list(string))
    thresholds       = optional(list(number), [0.5, 0.8, 1.0])
    forecast_percent = optional(number, 1.0)
  }))
  description = "Monthly budgets in the billing account currency. Leave project_numbers unset to cover the whole account."
}

variable "alert_emails" {
  type        = map(string)
  description = "Email channels for budget alerts, keyed by short name. At most five."
  default     = {}

  validation {
    condition     = length(var.alert_emails) <= 5
    error_message = "A budget accepts at most five notification channels."
  }
}

variable "labels" {
  type        = map(string)
  description = "Labels for the export dataset."
  default     = {}
}
