variable "use_organization" {
  type        = bool
  description = "Enable Organization-based Landing Zone integration. False deploys into project_id (single project mode)."
  default     = false
}

variable "project_id" {
  type        = string
  description = "Single project mode: the project that hosts the landing zone. Organization mode: the seed project, used for provider quota."
}

variable "project_number" {
  type        = string
  description = "Single project mode only: number of project_id. Ignored in organization mode."
  default     = null

  validation {
    condition     = var.use_organization || var.project_number != null
    error_message = "project_number is required when use_organization is false."
  }
}

variable "state_bucket" {
  type        = string
  description = "Terraform state bucket from bootstrap. Also where the organization state is read from."
}

variable "audit_log_services" {
  type        = list(string)
  description = "Single project mode only: services with Data Access audit logs, from bootstrap. Organization mode reads them from the organization layer."
  default     = []
}

variable "kms_strategy" {
  type        = string
  description = "google-managed (dev and test) or customer-managed (prod)."

  validation {
    condition     = contains(["google-managed", "customer-managed"], var.kms_strategy)
    error_message = "kms_strategy must be google-managed or customer-managed."
  }
}

variable "name_prefix" {
  type        = string
  description = "Naming prefix."
  default     = "citric-123456789012-org"
}

variable "organization" {
  type        = string
  description = "Logical organization name used in labels."
  default     = "citric-123456789012-org"
}

variable "region" {
  type        = string
  description = "Primary region."
  default     = "africa-south1"
}

variable "dr_region" {
  type        = string
  description = "Recovery region."
  default     = "europe-west1"
}

variable "labels" {
  type        = map(string)
  description = "Extra labels."
  default     = {}
}

variable "github_owner" {
  type        = string
  description = "GitHub owner allowed to authenticate."
}

variable "github_owner_id" {
  type        = string
  description = "Numeric GitHub owner ID. Empty skips the check."
  default     = ""
}

variable "github_repositories" {
  type = map(object({
    repository         = string
    github_environment = optional(string)
    deploy             = optional(bool, false)
  }))
  description = "Repositories bound to Workload Identity Federation."
  default     = {}
}

variable "platform_admin_members" {
  type        = list(string)
  description = "Members that may impersonate the platform service account."
  default     = []
}

variable "notification_emails" {
  type        = map(string)
  description = "Email notification channels keyed by short name."
  default     = {}
}

variable "secret_names" {
  type        = list(string)
  description = "Secret containers to create."
  default     = []
}

variable "enable_nat" {
  type        = bool
  description = "Create Cloud NAT. It is billed."
  default     = true
}

variable "public_web_ports" {
  type        = list(string)
  description = "Ports open to the internet for instances tagged public-web."
  default     = ["443"]
}

variable "key_ring_suffix" {
  type        = string
  description = "Optional key ring suffix."
  default     = ""
}

variable "log_bucket_location" {
  type        = string
  description = "Log bucket location. Null uses the primary region."
  default     = null
}

variable "log_retention_days" {
  type        = number
  description = "Log bucket retention in days."
  default     = 30
}

variable "public_cidr" {
  type        = string
  description = "Public subnet range."
}

variable "private_cidr" {
  type        = string
  description = "Private subnet range."
}

variable "dr_private_cidr" {
  type        = string
  description = "Recovery private subnet range. Null skips it."
  default     = null
}

variable "enable_shared_alerts" {
  type        = bool
  description = "Shared alert catalogue for workloads (GKE container errors, Cloud NAT drops). Other repositories read it from the outputs and create no alert policies."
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
