variable "directory_customer_id" {
  type        = string
  description = "Cloud Identity customer ID, for example C0123abcd. Find it with: gcloud organizations list."
}

variable "domain" {
  type        = string
  description = "Primary domain of the Cloud Identity account. Group emails use it."
}

variable "groups" {
  type = map(object({
    description = string
    members     = optional(list(string), [])
    managers    = optional(list(string), [])
  }))
  description = "Groups keyed by short name. The email is gcp-<name>@<domain> with underscores replaced by hyphens."
}
