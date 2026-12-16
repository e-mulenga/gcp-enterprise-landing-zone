# Google enforces some constraints on new organizations. Importing them avoids "already exists" errors.
import {
  for_each = var.existing_org_policies

  to = module.organization.google_org_policy_policy.this[each.value]
  id = "organizations/${var.org_id}/policies/${each.value}"
}
