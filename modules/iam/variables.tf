variable "org_id" {
  type        = string
  description = "Numeric organization ID."
}

variable "directory_customer_id" {
  type        = string
  description = "Cloud Identity customer ID."
}

variable "groups" {
  type        = map(string)
  description = "Google Groups by role key => group email."
}

variable "create_groups" {
  type        = bool
  description = "Create the groups in Cloud Identity. Leave false when an identity provider syncs them."
  default     = false
}

variable "organization_roles" {
  type        = map(list(string))
  description = "Group key => organization roles."
  default     = {}
}

variable "folder_roles" {
  type = map(object({
    group  = string
    folder = string
    roles  = list(string)
  }))
  description = "Folder IAM keyed by a stable name. folder is folders/<id>."
  default     = {}
}

variable "project_roles" {
  type = map(object({
    group   = string
    project = string
    roles   = list(string)
  }))
  description = "Project IAM keyed by a stable name."
  default     = {}
}

variable "restrict_default_org_roles" {
  type        = bool
  description = "Replace the domain-wide Project Creator and Billing Account Creator grants."
  default     = true
}

variable "project_creator_members" {
  type        = list(string)
  description = "The only members that keep organization-wide Project Creator."
  default     = []
}

variable "break_glass_users" {
  type        = list(string)
  description = "Cloud-only emergency accounts with standing Organization Administrator."
  default     = []

  validation {
    condition     = length(var.break_glass_users) == 0 || length(var.break_glass_users) >= 2
    error_message = "Use at least two break-glass accounts, or none."
  }
}

variable "ci_project_id" {
  type        = string
  description = "Project that owns pipeline service accounts."
}

variable "workload_identity_pool_name" {
  type        = string
  description = "Full pool resource name from bootstrap."
}

variable "github_owner" {
  type        = string
  description = "GitHub user or organization that owns the repositories."
}

variable "ci_identities" {
  type = map(object({
    repository         = string
    github_environment = optional(string)
    organization_roles = optional(list(string), [])
  }))
  description = "Pipeline identities for downstream repositories. Set github_environment to require a protected environment."
  default     = {}

  validation {
    condition     = alltrue([for k in keys(var.ci_identities) : can(regex("^[a-z][a-z0-9-]{2,26}$", k))])
    error_message = "ci_identities keys must be 3-27 lowercase letters, digits or hyphens."
  }
}

variable "jit_entitlements" {
  type = map(object({
    resource         = string
    resource_type    = string
    roles            = list(string)
    eligible_groups  = list(string)
    approver_groups  = list(string)
    max_duration     = optional(string, "3600s")
    notify_addresses = optional(list(string), [])
  }))
  description = "Privileged Access Manager entitlements. Group lists hold group keys."
  default     = {}
}
