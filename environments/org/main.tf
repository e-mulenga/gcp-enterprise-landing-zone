locals {
  seed_project_id = "${var.prefix}-b-seed-${var.project_suffix}"
  state_bucket    = coalesce(var.state_bucket_override, "${var.prefix}-b-tfstate-${var.project_suffix}")
  bootstrap       = data.terraform_remote_state.bootstrap.outputs.bootstrap
  regions         = { primary = var.primary_region, dr = var.dr_region }
  org_parent      = "organizations/${var.org_id}"

  top_level_folders = {
    prod       = "Production"
    nonprod    = "Non-Production"
    shared     = "Shared Services"
    security   = "Security"
    networking = "Networking"
    sandbox    = "Sandboxes"
  }

  child_folders = {
    dev  = { display_name = "Development", parent_key = "nonprod" }
    test = { display_name = "Test", parent_key = "nonprod" }
  }

  # Environment tag per folder. Child folders inherit their parent's tag unless bound themselves.
  folder_environment = {
    prod       = "prod"
    dev        = "dev"
    test       = "test"
    shared     = "shared"
    security   = "shared"
    networking = "shared"
    sandbox    = "sandbox"
  }
}

data "terraform_remote_state" "bootstrap" {
  backend = "gcs"

  config = merge(
    { bucket = local.state_bucket, prefix = "gcp-enterprise-landing-zone/bootstrap" },
    var.impersonate_service_account == null ? {} : { impersonate_service_account = var.impersonate_service_account },
  )
}

data "google_organization" "this" {
  organization = local.org_parent
}

module "folders" {
  source = "../../modules/folders"

  parent              = local.org_parent
  top_level_folders   = local.top_level_folders
  child_folders       = local.child_folders
  deletion_protection = var.protect_resources
}

module "organization" {
  source = "../../modules/organization"

  org_id                             = var.org_id
  domain                             = var.domain
  directory_customer_id              = data.google_organization.this.directory_customer_id
  allowed_locations                  = var.allowed_locations
  allowed_policy_member_customer_ids = var.allowed_policy_member_customer_ids
  disabled_policies                  = var.disabled_org_policies
  essential_contacts                 = var.essential_contacts

  # Billing export and budget notifications use Google-owned accounts outside the domain.
  # Production must use customer-managed keys from the central KMS project.
  policy_overrides = merge(var.policy_overrides, {
    prod-cmek-required = {
      parent        = module.folders.ids["prod"]
      constraint    = "gcp.restrictNonCmekServices"
      denied_values = sort(var.prod_cmek_services)
    }
    prod-cmek-key-source = {
      parent         = module.folders.ids["prod"]
      constraint     = "gcp.restrictCmekCryptoKeyProjects"
      allowed_values = ["projects/${module.projects["kms"].project_id}"]
    }
    billing-domain-sharing = {
      parent     = "projects/${module.projects["billing"].project_id}"
      constraint = "iam.allowedPolicyMemberDomains"
      allow_all  = true
    }
  })

  tags = {
    environment = {
      description = "Deployment environment"
      values      = ["dev", "test", "prod", "shared", "sandbox"]
    }
    data-classification = {
      description = "Sensitivity of the data held"
      values      = ["public", "internal", "confidential", "restricted"]
    }
  }

  folder_tag_bindings = {
    for key, env in local.folder_environment : key => {
      folder = module.folders.ids[key]
      tag    = "environment/${env}"
    }
  }
}
