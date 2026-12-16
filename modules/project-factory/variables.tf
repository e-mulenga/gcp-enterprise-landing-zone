variable "project_id" {
  description = "Globally unique project ID."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{4,28}[a-z0-9]$", var.project_id))
    error_message = "project_id must be 6-30 lowercase letters, digits or hyphens and start with a letter."
  }
}

variable "name" {
  description = "Project display name. Defaults to the project ID."
  type        = string
  default     = null
}

variable "folder_id" {
  description = "Folder that owns the project (folders/<id>)."
  type        = string
}

variable "billing_account" {
  description = "Billing account ID."
  type        = string
}

variable "labels" {
  description = "Project labels. environment, cost_center, owner and application are mandatory."
  type        = map(string)

  validation {
    condition = alltrue([
      for k in ["environment", "cost_center", "owner", "application"] : contains(keys(var.labels), k)
    ])
    error_message = "labels must include environment, cost_center, owner and application."
  }

  validation {
    condition     = alltrue([for v in values(var.labels) : can(regex("^[a-z0-9_-]{1,63}$", v))])
    error_message = "label values may only contain lowercase letters, digits, underscores and hyphens."
  }
}

variable "activate_apis" {
  description = "APIs to enable."
  type        = set(string)
  default     = []
}

variable "service_identities" {
  description = "APIs whose service agent must exist before IAM or CMEK grants."
  type        = set(string)
  default     = []
}

variable "group_roles" {
  description = "Project IAM: member (group:..., serviceAccount:...) => roles. Members must be known at plan time."
  type        = map(list(string))
  default     = {}
}

variable "protect" {
  description = "Add a lien so the project cannot be deleted by accident."
  type        = bool
  default     = false
}

variable "deletion_policy" {
  description = "PREVENT, ABANDON or DELETE."
  type        = string
  default     = "PREVENT"

  validation {
    condition     = contains(["PREVENT", "ABANDON", "DELETE"], var.deletion_policy)
    error_message = "deletion_policy must be PREVENT, ABANDON or DELETE."
  }
}

variable "metrics_scope_project" {
  description = "Monitoring project whose metrics scope should include this project."
  type        = string
  default     = null
}

variable "shared_vpc_host_project" {
  description = "Attach this project to a Shared VPC host project."
  type        = string
  default     = null
}

variable "attach_to_shared_vpc" {
  description = "Set true with shared_vpc_host_project. A separate flag keeps the count known at plan time."
  type        = bool
  default     = false
}

variable "quotas" {
  description = "Quota preferences keyed by a stable name."
  type = map(object({
    service         = string
    quota_id        = string
    preferred_value = string
    dimensions      = optional(map(string), {})
    contact_email   = optional(string)
  }))
  default = {}
}
