module "iam" {
  source = "../../modules/iam"

  org_id                = var.org_id
  directory_customer_id = data.google_organization.this.directory_customer_id
  groups                = var.groups
  create_groups         = var.create_groups
  organization_roles    = var.organization_roles
  break_glass_users     = var.break_glass_users

  folder_roles = {
    for k, b in var.folder_roles : k => merge(b, { folder = module.folders.ids[b.folder] })
  }

  project_roles = {
    security-kms = { group = "security_admins", project = module.projects["kms"].project_id, roles = ["roles/cloudkms.admin"] }
    security-ops = { group = "security_admins", project = module.projects["secops"].project_id, roles = ["roles/secretmanager.admin"] }
    platform-ci  = { group = "platform_admins", project = module.projects["cicd"].project_id, roles = ["roles/artifactregistry.admin"] }
    monitoring   = { group = "platform_admins", project = module.projects["monitoring"].project_id, roles = ["roles/monitoring.editor"] }
  }

  project_creator_members = concat(
    ["serviceAccount:${local.bootstrap.service_accounts["org"]}"],
    var.project_creator_members,
  )

  ci_project_id               = local.bootstrap.seed_project_id
  workload_identity_pool_name = local.bootstrap.workload_identity_pool_name
  github_owner                = local.bootstrap.github_owner
  ci_identities               = var.ci_identities

  jit_entitlements = {
    for k, e in var.jit_entitlements : k => {
      resource         = e.scope == "organization" ? local.org_parent : module.folders.ids[e.scope]
      resource_type    = e.scope == "organization" ? "Organization" : "Folder"
      roles            = e.roles
      eligible_groups  = e.eligible_groups
      approver_groups  = e.approver_groups
      max_duration     = e.max_duration
      notify_addresses = e.notify_addresses
    }
  }
}

# ---------------------------------------------------------------- Landing Zone environment pipelines
locals {
  environments = ["dev", "test", "prod"]

  env_sa = { for env in local.environments : env => "serviceAccount:${local.bootstrap.service_accounts[env]}" }

  env_folder_roles = merge([
    for env in local.environments : {
      for role in [
        "roles/compute.xpnAdmin",
        "roles/resourcemanager.folderViewer",
        "roles/resourcemanager.lienModifier",
        "roles/resourcemanager.projectCreator",
        "roles/resourcemanager.projectIamAdmin",
      ] : "${env}|${role}" => { env = env, role = role }
    }
  ]...)

  env_org_roles = merge([
    for env in local.environments : {
      for role in ["roles/accesscontextmanager.policyEditor", "roles/browser"] :
      "${env}|${role}" => { env = env, role = role }
    }
  ]...)

  # What each environment pipeline needs inside the shared projects.
  env_project_grants = {
    hub-network = { project = "nethub", role = "roles/compute.networkAdmin" }
    hub-dns     = { project = "nethub", role = "roles/dns.admin" }
    hub-peer    = { project = "nethub", role = "roles/dns.peer" }
    metrics     = { project = "monitoring", role = "roles/monitoring.admin" }
    kms         = { project = "kms", role = "roles/cloudkms.admin" }
  }

  env_project_roles = merge([
    for env in local.environments : {
      for k, g in local.env_project_grants : "${env}|${k}" => merge(g, { env = env })
      # Only prod uses customer-managed keys.
      if k != "kms" || env == "prod"
    }
  ]...)
}

resource "google_folder_iam_member" "env_pipeline" {
  for_each = local.env_folder_roles

  folder = module.folders.ids[each.value.env]
  role   = each.value.role
  member = local.env_sa[each.value.env]
}

resource "google_organization_iam_member" "env_pipeline" {
  for_each = local.env_org_roles

  org_id = var.org_id
  role   = each.value.role
  member = local.env_sa[each.value.env]
}

resource "google_project_iam_member" "env_pipeline" {
  for_each = local.env_project_roles

  project = module.projects[each.value.project].project_id
  role    = each.value.role
  member  = local.env_sa[each.value.env]
}

# ---------------------------------------------------------------- state access for downstream repositories
locals {
  state_objects = "projects/_/buckets/${local.state_bucket}/objects"

  ci_state_reads = merge([
    for name in keys(var.ci_identities) : {
      for layer in concat(["org"], local.environments) : "${name}|${layer}" => { name = name, layer = layer }
    }
  ]...)
}

resource "google_storage_bucket_iam_member" "ci_state_list" {
  for_each = var.ci_identities

  bucket = local.state_bucket
  role   = local.bootstrap.state_lister_role
  member = "serviceAccount:${module.iam.ci_service_accounts[each.key]}"
}

resource "google_storage_bucket_iam_member" "ci_state_read" {
  for_each = local.ci_state_reads

  bucket = local.state_bucket
  role   = "roles/storage.objectViewer"
  member = "serviceAccount:${module.iam.ci_service_accounts[each.value.name]}"

  condition {
    title      = "read-${each.value.layer}-contract"
    expression = "resource.name.startsWith(\"${local.state_objects}/gcp-enterprise-landing-zone/${each.value.layer}/\")"
  }
}

resource "google_storage_bucket_iam_member" "ci_state_write" {
  for_each = var.ci_identities

  bucket = local.state_bucket
  role   = "roles/storage.objectAdmin"
  member = "serviceAccount:${module.iam.ci_service_accounts[each.key]}"

  condition {
    title      = "own-state"
    expression = "resource.name.startsWith(\"${local.state_objects}/workloads/${each.value.repository}/${each.value.github_environment == null ? "" : "${each.value.github_environment}/"}\")"
  }
}
