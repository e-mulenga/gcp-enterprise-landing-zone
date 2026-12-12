terraform {
  required_version = ">= 1.16.0, < 2.0.0"
}

variable "state_bucket" {
  type        = string
  description = "State bucket created by bootstrap."
}

data "terraform_remote_state" "organization" {
  backend = "gcs"

  config = {
    bucket = var.state_bucket
    prefix = "gcp-enterprise-landing-zone/organization"
  }
}

locals {
  org = data.terraform_remote_state.organization.outputs.organization
}

output "dev_project_id" {
  description = "Project that hosts the dev landing zone."
  value       = local.org.projects["dev"].id
}

output "dev_folder" {
  description = "Folder that holds the dev project."
  value       = local.org.folders["dev"]
}

output "platform_group" {
  description = "Group to grant access to instead of individual people."
  value       = local.org.groups["platform_admins"]
}

output "billing_export_dataset" {
  description = "BigQuery dataset for FinOps reporting."
  value       = local.org.billing.export_dataset
}
