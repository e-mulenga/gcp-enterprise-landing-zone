locals {
  environments = ["dev", "test", "prod"]

  folders = merge(
    { common = "common" },
    { for e in local.environments : e => e },
  )

  labels = merge(var.labels, {
    organization = var.organization
    managed_by   = "terraform"
    repository   = "gcp-enterprise-landing-zone"
  })

  env_folder_roles = merge(
    {
      for e in ["dev", "test"] : "platform-${e}" => {
        folder_id = module.folders.ids[e]
        group     = "platform_admins"
        roles     = var.platform_admin_roles
      }
    },
    {
      # Prod: people read. The prod service account deploys through the approved pipeline.
      "platform-prod-read" = {
        folder_id = module.folders.ids["prod"]
        group     = "platform_admins"
        roles     = ["roles/viewer"]
      }
    },
    var.prod_deploy_until == null ? {} : {
      "platform-prod-deploy" = {
        folder_id = module.folders.ids["prod"]
        group     = "platform_admins"
        roles     = var.platform_admin_roles
        condition = {
          title      = "prod-deploy-window"
          expression = "request.time < timestamp(\"${var.prod_deploy_until}\")"
        }
      }
    },
    {
      for e in local.environments : "network-${e}" => {
        folder_id = module.folders.ids[e]
        group     = "network_admins"
        roles     = ["roles/compute.networkAdmin"]
      }
    },
  )
}

module "folders" {
  source = "../modules/folders"

  parent              = "organizations/${var.org_id}"
  folders             = local.folders
  deletion_protection = var.folder_deletion_protection
}

# Guardrails first, so every project is created under them.
module "org_policies" {
  source = "../modules/org-policies"

  org_id                            = var.org_id
  prod_folder_id                    = module.folders.ids["prod"]
  directory_customer_id             = var.directory_customer_id
  allowed_domains                   = ["@${var.domain}"]
  allowed_locations                 = var.allowed_locations
  allowed_workload_identity_issuers = var.allowed_workload_identity_issuers
  allowed_aws_accounts              = var.allowed_aws_accounts
  cmek_required_services            = var.cmek_required_services
  dry_run                           = var.policy_dry_run
}

module "projects" {
  source = "../modules/projects"

  billing_account = var.billing_account
  apis            = var.enabled_apis
  labels          = local.labels
  deletion_policy = var.project_deletion_policy

  projects = {
    for e in local.environments : e => {
      project_id = "${var.name_prefix}-${e}${var.project_id_suffix}"
      name       = "${var.name_prefix}-${e}"
      folder_id  = module.folders.ids[e]
      labels     = { environment = e }
    }
  }

  depends_on = [module.org_policies]
}

module "cloud_identity" {
  source = "../modules/cloud-identity"

  directory_customer_id = var.directory_customer_id
  domain                = var.domain
  groups                = var.groups
}

module "iam" {
  source = "../modules/org-iam"

  org_id          = var.org_id
  group_emails    = module.cloud_identity.group_emails
  billing_account = var.billing_account

  organization_roles = {
    organization_admins = ["roles/resourcemanager.organizationAdmin", "roles/resourcemanager.folderAdmin"]
    security_admins     = ["roles/orgpolicy.policyAdmin", "roles/iam.securityReviewer"]
    auditors            = ["roles/iam.securityReviewer", "roles/logging.viewer", "roles/monitoring.viewer"]
    platform_admins     = ["roles/browser"]
    finops_viewers      = ["roles/billing.viewer"]
  }

  billing_roles = {
    billing_admins = ["roles/billing.admin"]
    finops_viewers = ["roles/billing.viewer"]
  }

  folder_roles               = local.env_folder_roles
  audit_log_services         = var.audit_log_services
  restrict_default_org_roles = var.restrict_default_org_roles

  depends_on = [module.cloud_identity]
}

module "billing" {
  source = "../modules/billing"

  billing_account = var.billing_account
  project_id      = var.project_id
  name_prefix     = var.name_prefix
  export_location = var.billing_export_location
  alert_emails    = var.budget_alert_emails
  labels          = local.labels
  export_viewers  = ["group:${module.cloud_identity.group_emails["finops_viewers"]}"]

  budgets = merge(
    {
      for e in local.environments : e => {
        amount          = var.budget_amounts[e]
        project_numbers = [module.projects.projects[e].number]
      }
    },
    { total = { amount = var.budget_amounts["total"] } },
  )

  depends_on = [module.cloud_identity]
}
