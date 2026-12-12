locals {
  member = { for k, e in var.group_emails : k => "group:${e}" }

  org_pairs = merge([
    for g, roles in var.organization_roles : {
      for r in roles : "${g}|${r}" => { group = g, role = r }
    }
  ]...)

  folder_pairs = merge([
    for k, b in var.folder_roles : {
      for r in b.roles : "${k}|${r}" => { folder = b.folder_id, group = b.group, role = r, condition = b.condition }
    }
  ]...)

  billing_pairs = merge([
    for g, roles in var.billing_roles : {
      for r in roles : "${g}|${r}" => { group = g, role = r }
    }
  ]...)
}

resource "google_organization_iam_member" "groups" {
  for_each = local.org_pairs

  org_id = var.org_id
  role   = each.value.role
  member = local.member[each.value.group]
}

resource "google_folder_iam_member" "groups" {
  for_each = local.folder_pairs

  folder = each.value.folder
  role   = each.value.role
  member = local.member[each.value.group]

  dynamic "condition" {
    for_each = each.value.condition == null ? [] : [each.value.condition]
    content {
      title      = condition.value.title
      expression = condition.value.expression
    }
  }
}

resource "google_billing_account_iam_member" "groups" {
  for_each = local.billing_pairs

  billing_account_id = var.billing_account
  role               = each.value.role
  member             = local.member[each.value.group]
}

# New organizations let every user in the domain create projects and billing accounts.
# These authoritative bindings replace that default.
resource "google_organization_iam_binding" "project_creator" {
  count = var.restrict_default_org_roles ? 1 : 0

  org_id  = var.org_id
  role    = "roles/resourcemanager.projectCreator"
  members = [for g in var.project_creator_groups : local.member[g]]
}

resource "google_organization_iam_binding" "billing_creator" {
  count = var.restrict_default_org_roles ? 1 : 0

  org_id  = var.org_id
  role    = "roles/billing.creator"
  members = [for g in var.billing_creator_groups : local.member[g]]
}

resource "google_organization_iam_audit_config" "this" {
  for_each = toset(var.audit_log_services)

  org_id  = var.org_id
  service = each.value

  audit_log_config {
    log_type = "ADMIN_READ"
  }
  audit_log_config {
    log_type = "DATA_READ"
  }
  audit_log_config {
    log_type = "DATA_WRITE"
  }
}
