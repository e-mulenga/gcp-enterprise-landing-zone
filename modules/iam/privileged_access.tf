resource "google_privileged_access_manager_entitlement" "this" {
  for_each = var.jit_entitlements

  entitlement_id       = each.key
  parent               = each.value.resource
  location             = "global"
  max_request_duration = each.value.max_duration

  eligible_users {
    principals = [for g in each.value.eligible_groups : local.group_members[g]]
  }

  privileged_access {
    gcp_iam_access {
      resource      = "//cloudresourcemanager.googleapis.com/${each.value.resource}"
      resource_type = "cloudresourcemanager.googleapis.com/${each.value.resource_type}"

      dynamic "role_bindings" {
        for_each = each.value.roles
        content {
          role = role_bindings.value
        }
      }
    }
  }

  requester_justification_config {
    unstructured {}
  }

  approval_workflow {
    manual_approvals {
      require_approver_justification = true

      steps {
        approvals_needed          = 1
        approver_email_recipients = each.value.notify_addresses

        approvers {
          principals = [for g in each.value.approver_groups : local.group_members[g]]
        }
      }
    }
  }

  additional_notification_targets {
    admin_email_recipients = each.value.notify_addresses
  }

  depends_on = [google_organization_iam_member.pam_service_agent]
}

resource "google_organization_iam_member" "pam_service_agent" {
  count = length(var.jit_entitlements) > 0 ? 1 : 0

  org_id = var.org_id
  role   = "roles/privilegedaccessmanager.serviceAgent"
  member = "serviceAccount:service-org-${var.org_id}@gcp-sa-pam.iam.gserviceaccount.com"
}
