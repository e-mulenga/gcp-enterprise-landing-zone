variable "project_id" {
  type        = string
  description = "Seed project. Holds the state bucket, the billing export dataset and the budget alert channels."
}

variable "name_prefix" {
  type        = string
  description = "Naming prefix. Environment projects are named <name_prefix>-<environment>."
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

variable "labels" {
  type        = map(string)
  description = "Labels applied to projects and billing resources."
  default     = {}
}

variable "org_id" {
  type        = string
  description = "Numeric organization ID. Find it with: gcloud organizations list."

  validation {
    condition     = can(regex("^[0-9]+$", var.org_id))
    error_message = "org_id must be numeric."
  }
}

variable "billing_account" {
  type        = string
  description = "Billing account ID, for example 012345-6789AB-CDEF01."

  validation {
    condition     = can(regex("^[0-9A-F]{6}-[0-9A-F]{6}-[0-9A-F]{6}$", var.billing_account))
    error_message = "billing_account must look like 012345-6789AB-CDEF01."
  }
}

variable "directory_customer_id" {
  type        = string
  description = "Cloud Identity customer ID, for example C0123abcd."
}

variable "domain" {
  type        = string
  description = "Primary Cloud Identity domain."
}

variable "project_id_suffix" {
  type        = string
  description = "Optional suffix that makes project IDs unique, for example -01. Project IDs are global and cannot be reused."
  default     = ""
}

variable "project_deletion_policy" {
  type        = string
  description = "PREVENT blocks project deletion by Terraform. Use DELETE only for teardown."
  default     = "PREVENT"
}

variable "folder_deletion_protection" {
  type        = bool
  description = "Block deletion of folders."
  default     = true
}

variable "enabled_apis" {
  type        = list(string)
  description = "APIs enabled in every environment project."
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
  ]
}

variable "allowed_locations" {
  type        = list(string)
  description = "Value groups where resources may be created."
  default     = ["in:africa-south1-locations", "in:europe-west1-locations"]
}

variable "allowed_workload_identity_issuers" {
  type        = list(string)
  description = "Identity providers that workload identity pools may trust."
  default     = ["https://token.actions.githubusercontent.com"]
}

variable "allowed_aws_accounts" {
  type        = list(string)
  description = "AWS account IDs that workload identity pools may trust. Empty skips the policy. Add the account to use AWS federation."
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

variable "policy_dry_run" {
  type        = bool
  description = "Write the organization policies as dry runs first. Violations are logged and nothing is blocked."
  default     = false
}

variable "groups" {
  type = map(object({
    description = string
    members     = optional(list(string), [])
    managers    = optional(list(string), [])
  }))
  description = "Cloud Identity groups. Add the people who need access as members."
  default = {
    organization_admins = { description = "Organization and folder administration. Keep it to two or three people." }
    security_admins     = { description = "Organization policy and security review." }
    network_admins      = { description = "Network administration in the environment folders." }
    platform_admins     = { description = "Platform engineers who run the landing zone." }
    billing_admins      = { description = "Billing account administration." }
    finops_viewers      = { description = "Read access to billing data and budgets." }
    auditors            = { description = "Read-only access to logs and security settings." }
  }
}

variable "platform_admin_roles" {
  type        = list(string)
  description = "Roles that platform_admins hold in the dev and test folders. No Owner role."
  default = [
    "roles/compute.networkAdmin",
    "roles/compute.securityAdmin",
    "roles/cloudkms.admin",
    "roles/secretmanager.admin",
    "roles/artifactregistry.admin",
    "roles/storage.admin",
    "roles/logging.admin",
    "roles/monitoring.admin",
    "roles/iam.serviceAccountAdmin",
    "roles/iam.workloadIdentityPoolAdmin",
    "roles/resourcemanager.projectIamAdmin",
    "roles/serviceusage.serviceUsageAdmin",
  ]
}

variable "prod_deploy_until" {
  type        = string
  description = "RFC 3339 time, for example 2026-12-31T23:59:00Z. Until then platform_admins can deploy to prod. Null leaves prod read-only for people, and the prod service account deploys."
  default     = null
}

variable "restrict_default_org_roles" {
  type        = bool
  description = "Replace the default Project Creator and Billing Account Creator grants. Authoritative: apply only after the groups have members."
  default     = false
}

variable "audit_log_services" {
  type        = list(string)
  description = "Services with Data Access audit logs across the organization."
  default = [
    "cloudkms.googleapis.com",
    "secretmanager.googleapis.com",
    "iam.googleapis.com",
    "sts.googleapis.com",
    "cloudresourcemanager.googleapis.com",
  ]
}

variable "budget_amounts" {
  type        = map(number)
  description = "Monthly budget per environment and a total, in the billing account currency. Keys: dev, test, prod, total."
  default = {
    dev   = 10
    test  = 10
    prod  = 50
    total = 75
  }
}

variable "budget_alert_emails" {
  type        = map(string)
  description = "Email addresses for budget alerts, at most five."
  default     = {}
}

variable "billing_export_location" {
  type        = string
  description = "BigQuery location for the billing export. africa-south1 is not supported."
  default     = "europe-west1"
}
