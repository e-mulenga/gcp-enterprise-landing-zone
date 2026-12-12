variable "project_id" {
  type        = string
  description = "Existing project that hosts every environment."
}

variable "region" {
  type        = string
  description = "Primary region. Also the state bucket location."
  default     = "africa-south1"
}

variable "state_bucket_name" {
  type        = string
  description = "State bucket name. Null uses <project_id>-tfstate."
  default     = null
}

variable "state_bucket_location" {
  type        = string
  description = "GCS location for the Terraform state bucket (e.g., US or a regional location)."
  default     = "US"
}

variable "state_reader_members" {
  type        = list(string)
  description = "Members that read state, for example downstream repository service accounts."
  default     = []
}

variable "audit_log_services" {
  type        = list(string)
  description = "Services with Data Access audit logs."
  default = [
    "cloudkms.googleapis.com",
    "secretmanager.googleapis.com",
    "iam.googleapis.com",
    "sts.googleapis.com",
  ]
}

variable "enabled_apis" {
  type        = list(string)
  description = "APIs enabled in the project."
  default = [
    "compute.googleapis.com",
    "cloudkms.googleapis.com",
    "secretmanager.googleapis.com",
    "artifactregistry.googleapis.com",
    "storage.googleapis.com",
    "logging.googleapis.com",
    "monitoring.googleapis.com",
    "iam.googleapis.com",
    "iamcredentials.googleapis.com",
    "sts.googleapis.com",
    "cloudresourcemanager.googleapis.com",
    "serviceusage.googleapis.com",
    "orgpolicy.googleapis.com",
    "cloudbilling.googleapis.com",
    "billingbudgets.googleapis.com",
    "cloudidentity.googleapis.com",
    "bigquery.googleapis.com",
  ]
}

variable "labels" {
  type        = map(string)
  description = "Labels for the state bucket."
  default     = {}
}

variable "kms_strategy" {
  description = "google-managed or customer-managed"
  type        = string

  validation {
    condition = contains(
      ["google-managed", "customer-managed"],
      var.kms_strategy
    )

    error_message = "kms_strategy must be google-managed or customer-managed."
  }
}
