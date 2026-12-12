variable "org_id" {
  type        = string
  description = "Numeric organization ID."
}

variable "prod_folder_id" {
  type        = string
  description = "Production folder (folders/123). CMEK policies apply here only."
}

variable "directory_customer_id" {
  type        = string
  description = "Cloud Identity customer ID that may hold IAM roles (domain-restricted sharing)."
}

variable "allowed_domains" {
  type        = list(string)
  description = "Domains allowed as Essential Contacts, written as @example.com."
}

variable "allowed_locations" {
  type        = list(string)
  description = "Value groups where resources may be created, for example in:africa-south1-locations."
}

variable "allowed_workload_identity_issuers" {
  type        = list(string)
  description = "Identity providers workload identity pools may trust."
  default     = ["https://token.actions.githubusercontent.com"]
}

variable "allowed_aws_accounts" {
  type        = list(string)
  description = "AWS account IDs workload identity pools may trust. Empty skips the policy."
  default     = []
}

variable "cmek_required_services" {
  type        = list(string)
  description = "Services that must use customer-managed keys in the prod folder."
  default = [
    "storage.googleapis.com",
    "artifactregistry.googleapis.com",
    "secretmanager.googleapis.com",
    "bigquery.googleapis.com",
    "compute.googleapis.com",
  ]
}

variable "dry_run" {
  type        = bool
  description = "Write the policies as dry runs. Violations are logged, nothing is blocked. Use it before the first enforcement."
  default     = false
}
