variable "project_id" {
  type        = string
  description = "Project that hosts the identities."
}

variable "name" {
  type        = string
  description = "Resource name prefix, for example citric-123456789012-org-dev."
}

variable "environment" {
  type        = string
  description = "Environment name used in service account IDs."
}

variable "github_owner" {
  type        = string
  description = "GitHub user or organization allowed to authenticate."
}

variable "github_owner_id" {
  type        = string
  description = "Numeric GitHub owner ID. Prevents a renamed or recreated account from matching. Empty skips the check."
  default     = ""
}

variable "github_repositories" {
  type = map(object({
    repository         = string
    github_environment = optional(string)
    deploy             = optional(bool, false)
  }))
  description = "Repositories allowed to use Workload Identity Federation. deploy=true lets the repository impersonate the Terraform service account."
  default     = {}
}

variable "platform_admin_members" {
  type        = list(string)
  description = "Members allowed to impersonate the platform service account, for example user:you@example.com."
  default     = []
}

variable "terraform_roles" {
  type        = list(string)
  description = "Project roles for the Terraform service account."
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
    "roles/serviceusage.serviceUsageConsumer",
  ]
}

variable "github_actions_roles" {
  type        = list(string)
  description = "Project roles for the GitHub Actions service account."
  default = [
    "roles/artifactregistry.writer",
    "roles/logging.logWriter",
  ]
}

variable "platform_roles" {
  type        = list(string)
  description = "Project roles for the platform engineering service account."
  default = [
    "roles/viewer",
    "roles/monitoring.editor",
    "roles/artifactregistry.reader",
    "roles/logging.viewer",
  ]
}
