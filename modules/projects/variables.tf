variable "billing_account" {
  type        = string
  description = "Billing account ID linked to every project."
}

variable "projects" {
  type = map(object({
    project_id = string
    name       = string
    folder_id  = string
    labels     = optional(map(string), {})
  }))
  description = "Projects to create, keyed by short name."
}

variable "apis" {
  type        = list(string)
  description = "APIs enabled in every project."
}

variable "labels" {
  type        = map(string)
  description = "Labels applied to every project."
  default     = {}
}

variable "deletion_policy" {
  type        = string
  description = "PREVENT blocks project deletion by Terraform. DELETE allows teardown."
  default     = "PREVENT"

  validation {
    condition     = contains(["PREVENT", "DELETE", "ABANDON"], var.deletion_policy)
    error_message = "deletion_policy must be PREVENT, DELETE or ABANDON."
  }
}
