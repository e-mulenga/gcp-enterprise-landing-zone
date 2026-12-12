locals {
  emails = { for k in keys(var.groups) : k => "gcp-${replace(k, "_", "-")}@${var.domain}" }

  members = merge([
    for k, g in var.groups : {
      for m in g.members : "${k}|${m}" => { group = k, member = m, role = "MEMBER" }
    }
  ]...)

  managers = merge([
    for k, g in var.groups : {
      for m in g.managers : "${k}|${m}" => { group = k, member = m, role = "MANAGER" }
    }
  ]...)
}

# Security groups: people get access through these groups, never through direct bindings.
resource "google_cloud_identity_group" "this" {
  for_each = var.groups

  parent               = "customers/${var.directory_customer_id}"
  display_name         = "gcp-${replace(each.key, "_", "-")}"
  description          = each.value.description
  initial_group_config = "EMPTY"

  group_key {
    id = local.emails[each.key]
  }

  labels = {
    "cloudidentity.googleapis.com/groups.discussion_forum" = ""
    "cloudidentity.googleapis.com/groups.security"         = ""
  }
}

resource "google_cloud_identity_group_membership" "this" {
  for_each = merge(local.members, local.managers)

  group = google_cloud_identity_group.this[each.value.group].id

  preferred_member_key {
    id = each.value.member
  }

  roles {
    name = "MEMBER"
  }

  dynamic "roles" {
    for_each = each.value.role == "MANAGER" ? [1] : []
    content {
      name = "MANAGER"
    }
  }
}
