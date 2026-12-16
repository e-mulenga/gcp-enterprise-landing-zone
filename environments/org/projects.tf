locals {
  shared_projects = {
    logging = {
      code   = "logging"
      folder = "security"
      apis   = ["bigquery.googleapis.com", "pubsub.googleapis.com", "storage.googleapis.com"]
      agents = ["pubsub.googleapis.com"]
    }
    kms = {
      code   = "kms"
      folder = "security"
      apis   = ["cloudkms.googleapis.com"]
      agents = []
    }
    secops = {
      code   = "secops"
      folder = "security"
      apis   = ["dlp.googleapis.com", "securitycenter.googleapis.com"]
      agents = ["pubsub.googleapis.com", "secretmanager.googleapis.com"]
    }
    nethub = {
      code   = "nethub"
      folder = "networking"
      apis   = ["compute.googleapis.com", "dns.googleapis.com", "networkmanagement.googleapis.com", "servicenetworking.googleapis.com"]
      agents = []
    }
    cicd = {
      code   = "cicd"
      folder = "shared"
      apis = concat(
        ["cloudbuild.googleapis.com", "storage.googleapis.com"],
        var.enable_vulnerability_scanning ? ["containerscanning.googleapis.com"] : [],
      )
      agents = ["artifactregistry.googleapis.com"]
    }
    monitoring = {
      code   = "monitor"
      folder = "shared"
      apis   = []
      agents = []
    }
    billing = {
      code   = "billing"
      folder = "shared"
      apis   = ["bigquery.googleapis.com", "bigquerydatatransfer.googleapis.com", "billingbudgets.googleapis.com", "pubsub.googleapis.com"]
      agents = []
    }
  }
}

module "projects" {
  source   = "../../modules/project-factory"
  for_each = local.shared_projects

  project_id         = "${var.prefix}-c-${each.value.code}-${var.project_suffix}"
  folder_id          = module.folders.ids[each.value.folder]
  billing_account    = var.billing_account
  labels             = merge(var.labels, { environment = "shared", application = each.key })
  activate_apis      = toset(each.value.apis)
  service_identities = toset(each.value.agents)
  protect            = var.protect_resources
}
