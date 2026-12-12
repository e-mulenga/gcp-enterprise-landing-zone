locals {
  org  = "organizations/${var.org_id}"
  prod = var.prod_folder_id

  # kind: enforce (boolean), deny_all, allow (list), deny (list)
  org_policies = {
    # Identity
    "iam.managed.disableServiceAccountKeyCreation"    = { kind = "enforce" }
    "iam.managed.disableServiceAccountKeyUpload"      = { kind = "enforce" }
    "iam.automaticIamGrantsForDefaultServiceAccounts" = { kind = "enforce" }
    "iam.allowedPolicyMemberDomains"                  = { kind = "allow", values = [var.directory_customer_id] }
    "iam.workloadIdentityPoolProviders"               = { kind = "allow", values = var.allowed_workload_identity_issuers }
    "essentialcontacts.allowedContactDomains"         = { kind = "allow", values = var.allowed_domains }

    # Compute and network
    "compute.skipDefaultNetworkCreation"      = { kind = "enforce" }
    "compute.managed.requireOsLogin"          = { kind = "enforce" }
    "compute.managed.disableSerialPortAccess" = { kind = "enforce" }
    "compute.requireShieldedVm"               = { kind = "enforce" }
    "compute.vmExternalIpAccess"              = { kind = "deny_all" }

    # Data
    "storage.uniformBucketLevelAccess" = { kind = "enforce" }
    "storage.publicAccessPrevention"   = { kind = "enforce" }
    "sql.managed.restrictPublicIp"     = { kind = "enforce" }

    # Residency
    "gcp.resourceLocations" = { kind = "allow", values = var.allowed_locations }
  }

  aws_policy = length(var.allowed_aws_accounts) == 0 ? {} : {
    "iam.workloadIdentityPoolAwsAccounts" = { kind = "allow", values = var.allowed_aws_accounts }
  }

  all_org = merge(local.org_policies, local.aws_policy)

  policies = merge(
    { for c, p in local.all_org : "org|${c}" => merge(p, { parent = local.org, constraint = c, values = try(p.values, []) }) },
    {
      # Production must use customer-managed keys, and only keys that live in the prod folder.
      "prod|gcp.restrictNonCmekServices" = {
        parent     = local.prod
        constraint = "gcp.restrictNonCmekServices"
        kind       = "deny"
        values     = var.cmek_required_services
      }
      "prod|gcp.restrictCmekCryptoKeyProjects" = {
        parent     = local.prod
        constraint = "gcp.restrictCmekCryptoKeyProjects"
        kind       = "allow"
        values     = ["under:${var.prod_folder_id}"]
      }
    },
  )
}

resource "google_org_policy_policy" "this" {
  for_each = local.policies

  name   = "${each.value.parent}/policies/${each.value.constraint}"
  parent = each.value.parent

  dynamic "spec" {
    for_each = var.dry_run ? [] : [1]
    content {
      rules {
        enforce  = each.value.kind == "enforce" ? "TRUE" : null
        deny_all = each.value.kind == "deny_all" ? "TRUE" : null

        dynamic "values" {
          for_each = contains(["allow", "deny"], each.value.kind) ? [1] : []
          content {
            allowed_values = each.value.kind == "allow" ? each.value.values : null
            denied_values  = each.value.kind == "deny" ? each.value.values : null
          }
        }
      }
    }
  }

  dynamic "dry_run_spec" {
    for_each = var.dry_run ? [1] : []
    content {
      rules {
        enforce  = each.value.kind == "enforce" ? "TRUE" : null
        deny_all = each.value.kind == "deny_all" ? "TRUE" : null

        dynamic "values" {
          for_each = contains(["allow", "deny"], each.value.kind) ? [1] : []
          content {
            allowed_values = each.value.kind == "allow" ? each.value.values : null
            denied_values  = each.value.kind == "deny" ? each.value.values : null
          }
        }
      }
    }
  }
}
