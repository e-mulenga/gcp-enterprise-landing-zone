variable "org_id" {
  type        = string
  description = "Numeric organization ID."
}

variable "group_emails" {
  type        = map(string)
  description = "Group emails keyed by short name, from the cloud-identity module."
}

variable "organization_roles" {
  type        = map(list(string))
  description = "Organization roles per group."
  default     = {}
}

variable "folder_roles" {
  type = map(object({
    folder_id = string
    group     = string
    roles     = list(string)
    condition = optional(object({
      title      = string
      expression = string
    }))
  }))
  description = "Folder roles per group, with an optional IAM condition such as an expiry."
  default     = {}
}

variable "billing_account" {
  type        = string
  description = "Billing account ID."
}

variable "billing_roles" {
  type        = map(list(string))
  description = "Billing account roles per group."
  default     = {}
}

variable "audit_log_services" {
  type        = list(string)
  description = "Services with Data Access audit logs for the whole organization. Admin Activity logs are always on."
  default     = []
}

variable "restrict_default_org_roles" {
  type        = bool
  description = "Replace the default grants of Project Creator and Billing Account Creator with the groups below. Authoritative: apply it only after the groups have members."
  default     = false
}

variable "project_creator_groups" {
  type        = list(string)
  description = "Groups that may create projects when restrict_default_org_roles is true."
  default     = ["organization_admins"]
}

variable "billing_creator_groups" {
  type        = list(string)
  description = "Groups that may create billing accounts when restrict_default_org_roles is true."
  default     = ["billing_admins"]
}
