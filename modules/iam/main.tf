locals {
  group_members = { for k, email in var.groups : k => "group:${email}" }

  org_pairs = merge([
    for group, roles in var.organization_roles : {
      for role in roles : "${group}|${role}" => { group = group, role = role }
    }
  ]...)

  folder_pairs = merge([
    for key, b in var.folder_roles : {
      for role in b.roles : "${key}|${role}" => { folder = b.folder, group = b.group, role = role }
    }
  ]...)

  project_pairs = merge([
    for key, b in var.project_roles : {
      for role in b.roles : "${key}|${role}" => { project = b.project, group = b.group, role = role }
    }
  ]...)
}

resource "google_cloud_identity_group" "this" {
  for_each = var.create_groups ? var.groups : {}

  parent               = "customers/${var.directory_customer_id}"
  display_name         = each.key
  initial_group_config = "EMPTY"

  group_key {
    id = each.value
  }

  labels = {
    "cloudidentity.googleapis.com/groups.discussion_forum" = ""
    "cloudidentity.googleapis.com/groups.security"         = ""
  }
}

resource "google_organization_iam_member" "groups" {
  for_each = local.org_pairs

  org_id = var.org_id
  role   = each.value.role
  member = local.group_members[each.value.group]

  depends_on = [google_cloud_identity_group.this]
}

resource "google_folder_iam_member" "groups" {
  for_each = local.folder_pairs

  folder = each.value.folder
  role   = each.value.role
  member = local.group_members[each.value.group]

  depends_on = [google_cloud_identity_group.this]
}

resource "google_project_iam_member" "groups" {
  for_each = local.project_pairs

  project = each.value.project
  role    = each.value.role
  member  = local.group_members[each.value.group]

  depends_on = [google_cloud_identity_group.this]
}

# New organizations let the whole domain create projects and billing accounts.
# These authoritative bindings replace that grant.
resource "google_organization_iam_binding" "project_creator" {
  count = var.restrict_default_org_roles ? 1 : 0

  org_id  = var.org_id
  role    = "roles/resourcemanager.projectCreator"
  members = var.project_creator_members
}

resource "google_organization_iam_binding" "billing_creator" {
  count = var.restrict_default_org_roles ? 1 : 0

  org_id  = var.org_id
  role    = "roles/billing.creator"
  members = [local.group_members["billing_admins"]]
}

resource "google_organization_iam_member" "break_glass" {
  for_each = toset(var.break_glass_users)

  org_id = var.org_id
  role   = "roles/resourcemanager.organizationAdmin"
  member = "user:${each.value}"
}
