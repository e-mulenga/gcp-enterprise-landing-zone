locals {
  # APIs that need an explicitly created service agent before a key grant.
  identity_apis = {
    pubsub  = "pubsub.googleapis.com"
    secrets = "secretmanager.googleapis.com"
  }

  cmek_apis = {
    bigquery = "bigquery.googleapis.com"
    compute  = "compute.googleapis.com"
    gke      = "container.googleapis.com"
    pubsub   = "pubsub.googleapis.com"
    secrets  = "secretmanager.googleapis.com"
    storage  = "storage.googleapis.com"
  }

  cmek_key_names = {
    bigquery = "bigquery"
    compute  = "compute-disk"
    gke      = "gke-secrets"
    pubsub   = "pubsub"
    secrets  = "secrets"
    storage  = "storage"
  }

  # Every service project member that needs to use a subnet.
  subnet_users = merge(flatten([
    for name, sp in var.service_projects : [
      for subnet in sp.subnets : merge(
        {
          "${name}|${subnet}|cloudservices" = {
            subnet = subnet
            member = "serviceAccount:${module.service[name].number}@cloudservices.gserviceaccount.com"
          }
        },
        sp.gke ? {
          "${name}|${subnet}|gke" = {
            subnet = subnet
            member = "serviceAccount:service-${module.service[name].number}@container-engine-robot.iam.gserviceaccount.com"
          }
        } : {},
        {
          for ci in keys(sp.deployers) : "${name}|${subnet}|ci-${ci}" => {
            subnet = subnet
            member = "serviceAccount:${var.org.ci_service_accounts[ci]}"
          }
        },
      )
    ]
  ])...)

  cmek_grants = merge(flatten([
    for name, sp in var.service_projects : [
      for service in sp.cmek_services : {
        for alias in keys(local.regions) : "${name}/${service}/${alias}" => {
          project = name
          service = service
          alias   = alias
        }
      }
    ]
  ])...)
}

module "service" {
  source   = "../project-factory"
  for_each = var.service_projects

  project_id      = "${var.prefix}-${local.code}-${each.key}-${var.project_suffix}"
  folder_id       = local.folder_id
  billing_account = var.billing_account
  labels          = merge(local.labels, { application = each.value.application })

  activate_apis = setunion(
    ["compute.googleapis.com"],
    each.value.apis,
    each.value.gke ? ["container.googleapis.com"] : [],
    [for s in each.value.cmek_services : local.cmek_apis[s]],
  )

  service_identities = toset([
    for s in each.value.cmek_services : local.identity_apis[s] if contains(keys(local.identity_apis), s)
  ])

  group_roles = merge(
    { for group, roles in each.value.group_roles : var.org.groups[group] => roles },
    { for ci, roles in each.value.deployers : "serviceAccount:${var.org.ci_service_accounts[ci]}" => roles },
  )

  protect                 = var.protect_projects
  metrics_scope_project   = var.org.projects.monitoring.id
  shared_vpc_host_project = module.network.host_project_id
  attach_to_shared_vpc    = true
  quotas                  = each.value.quotas
}

resource "google_project_iam_member" "gke_host_agent" {
  for_each = { for k, sp in var.service_projects : k => sp if sp.gke }

  project = module.host.project_id
  role    = "roles/container.hostServiceAgentUser"
  member  = "serviceAccount:service-${module.service[each.key].number}@container-engine-robot.iam.gserviceaccount.com"
}

data "google_storage_project_service_account" "this" {
  for_each = { for k, sp in var.service_projects : k => sp if contains(sp.cmek_services, "storage") }

  project = module.service[each.key].project_id
}

data "google_bigquery_default_service_account" "this" {
  for_each = { for k, sp in var.service_projects : k => sp if contains(sp.cmek_services, "bigquery") }

  project = module.service[each.key].project_id
}

locals {
  # Service agent that uses each key. try() covers projects that do not request the service.
  cmek_members = {
    for k, g in local.cmek_grants : k => (
      g.service == "compute" ? "serviceAccount:service-${module.service[g.project].number}@compute-system.iam.gserviceaccount.com" :
      g.service == "gke" ? "serviceAccount:service-${module.service[g.project].number}@container-engine-robot.iam.gserviceaccount.com" :
      g.service == "storage" ? try(data.google_storage_project_service_account.this[g.project].member, null) :
      g.service == "bigquery" ? try("serviceAccount:${data.google_bigquery_default_service_account.this[g.project].email}", null) :
      try(module.service[g.project].service_agents[local.identity_apis[g.service]], null)
    )
  }
}

resource "google_kms_crypto_key_iam_member" "service_agents" {
  for_each = local.cmek_grants

  crypto_key_id = var.org.kms_key_ids["${each.value.alias}/${local.cmek_key_names[each.value.service]}"]
  role          = "roles/cloudkms.cryptoKeyEncrypterDecrypter"
  member        = local.cmek_members[each.key]
}

# Daily disk snapshots stored in the recovery region. Workloads attach the policy to disks.
resource "google_compute_resource_policy" "snapshots" {
  for_each = { for k, sp in var.service_projects : k => sp if sp.snapshots }

  project = module.service[each.key].project_id
  name    = "daily-snapshots"
  region  = local.regions.primary

  snapshot_schedule_policy {
    schedule {
      daily_schedule {
        days_in_cycle = 1
        start_time    = "23:00"
      }
    }
    retention_policy {
      max_retention_days    = 30
      on_source_disk_delete = "KEEP_AUTO_SNAPSHOTS"
    }
    snapshot_properties {
      storage_locations = [local.regions.dr]
      labels            = local.labels
    }
  }
}
