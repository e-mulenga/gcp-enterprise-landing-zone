variable "environment" {
  type        = string
  description = "Environment name."

  validation {
    condition     = contains(["dev", "test", "prod"], var.environment)
    error_message = "environment must be dev, test or prod."
  }
}

variable "org" {
  type        = any
  description = "The landing_zone output of the org root, read from remote state."

  validation {
    condition     = try(var.org.schema_version, "") == "1"
    error_message = "This module expects Landing Zone contract schema_version 1."
  }
}

variable "billing_account" {
  type        = string
  description = "Billing account ID."
}

variable "prefix" {
  type        = string
  description = "Short organization prefix used in project IDs."
}

variable "project_suffix" {
  type        = string
  description = "Four character suffix that makes project IDs unique."
}

variable "labels" {
  type        = map(string)
  description = "Common labels. Must include cost_center and owner."
}

variable "protect_projects" {
  type        = bool
  description = "Add deletion liens to the projects."
  default     = false
}

variable "network" {
  type = object({
    address_space = string
    subnets = map(object({
      region    = string
      cidr      = string
      secondary = optional(map(string), {})
      flow_logs = optional(bool, true)
    }))
    proxy_only_subnets = optional(map(object({
      region = string
      cidr   = string
    })), {})
    nat_regions                 = optional(set(string), ["primary"])
    private_service_access_cidr = optional(string)
    default_deny_egress         = optional(bool, false)
    google_api_vip              = optional(string, "private")
    connect_to_hub              = optional(bool, true)
    cloud_ids = optional(object({
      zone             = string
      severity         = optional(string, "MEDIUM")
      mirrored_subnets = list(string)
    }))
  })
  description = "Environment Shared VPC. nat_regions holds region aliases (primary, dr)."
}

variable "host_group_roles" {
  type        = map(list(string))
  description = "Group key => roles on the host project."
  default     = {}
}

variable "service_projects" {
  type = map(object({
    application   = string
    apis          = optional(set(string), [])
    subnets       = optional(set(string), [])
    gke           = optional(bool, false)
    group_roles   = optional(map(list(string)), {})
    deployers     = optional(map(list(string)), {})
    cmek_services = optional(set(string), [])
    cloud_armor   = optional(bool, false)
    snapshots     = optional(bool, false)
    quotas = optional(map(object({
      service         = string
      quota_id        = string
      preferred_value = string
      dimensions      = optional(map(string), {})
      contact_email   = optional(string)
    })), {})
  }))
  description = "Service projects keyed by a short name. group_roles uses group keys, deployers uses CI identity keys."
  default     = {}

  validation {
    condition     = alltrue([for k in keys(var.service_projects) : can(regex("^[a-z][a-z0-9-]{1,13}$", k))])
    error_message = "Service project keys must be 2-14 lowercase letters, digits or hyphens."
  }

  validation {
    condition = alltrue(flatten([
      for sp in values(var.service_projects) : [
        for s in sp.cmek_services : contains(["bigquery", "compute", "gke", "pubsub", "secrets", "storage"], s)
      ]
    ]))
    error_message = "cmek_services accepts bigquery, compute, gke, pubsub, secrets and storage."
  }

  validation {
    condition     = var.environment == "prod" || alltrue([for sp in values(var.service_projects) : length(sp.cmek_services) == 0])
    error_message = "cmek_services applies to prod only. Dev and test use Google-managed keys."
  }
}

variable "vpc_service_controls" {
  type = object({
    enabled  = optional(bool, true)
    enforced = optional(bool, false)
    restricted_services = optional(list(string), [
      "artifactregistry.googleapis.com",
      "bigquery.googleapis.com",
      "cloudkms.googleapis.com",
      "container.googleapis.com",
      "logging.googleapis.com",
      "monitoring.googleapis.com",
      "pubsub.googleapis.com",
      "secretmanager.googleapis.com",
      "storage.googleapis.com",
    ])
    access_levels = optional(list(string), [])
  })
  description = "Perimeter around this environment. Dry run until enforced is true."
  default     = {}
}
