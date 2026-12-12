# Governance

The organization layer lives in `organization/`. It is applied by a person with Organization Administrator, never by the pipeline.

![Resource hierarchy](../diagrams/hierarchy.png)

## Resource Manager

| Level | Resource | Notes |
|---|---|---|
| Organization | Your Cloud Identity organization | Created when you sign up for Cloud Identity Free and verify a domain |
| Folder `common` | Shared and platform projects | Move the seed project here, see [deployment](deployment.md) |
| Folders `dev`, `test`, `prod` | One per environment | Policies and IAM that differ by environment attach here |
| Projects | `<name_prefix>-<environment>` | No default network, billing linked, APIs enabled, deletion prevented |

Folders block deletion (`folder_deletion_protection`) and projects use `deletion_policy = PREVENT`. Switch to `DELETE` only for teardown. Project IDs are global, at most 30 characters, and cannot be reused after deletion. Set `project_id_suffix` if a name is taken.

## Organization policies

Policies are written as v2 policies. Set `policy_dry_run = true` for the first apply: violations are logged and nothing is blocked. Check the audit logs, then set it to `false`.

| Constraint | Effect |
|---|---|
| `iam.managed.disableServiceAccountKeyCreation` | No service account keys |
| `iam.managed.disableServiceAccountKeyUpload` | No uploaded keys |
| `iam.automaticIamGrantsForDefaultServiceAccounts` | Default service accounts get no automatic Editor role |
| `iam.allowedPolicyMemberDomains` | Only your Cloud Identity customer ID can hold roles. This also blocks `allUsers` |
| `iam.workloadIdentityPoolProviders` | Pools may trust GitHub Actions only, plus any issuer you add |
| `iam.workloadIdentityPoolAwsAccounts` | Added only when `allowed_aws_accounts` is set |
| `essentialcontacts.allowedContactDomains` | Contacts must be in your domain |
| `compute.skipDefaultNetworkCreation` | No default network |
| `compute.managed.requireOsLogin` | OS Login for SSH, tied to IAM |
| `compute.managed.disableSerialPortAccess` | No serial console |
| `compute.requireShieldedVm` | Shielded VM images only |
| `compute.vmExternalIpAccess` | No external IPs on VMs. Expose services through a load balancer |
| `storage.uniformBucketLevelAccess` | No object ACLs |
| `storage.publicAccessPrevention` | Buckets cannot be public |
| `sql.managed.restrictPublicIp` | No public Cloud SQL IPs |
| `gcp.resourceLocations` | Resources only in `africa-south1` and `europe-west1` |
| `gcp.restrictNonCmekServices` (prod folder) | Storage, Artifact Registry, Secret Manager, BigQuery and Compute need customer-managed keys |
| `gcp.restrictCmekCryptoKeyProjects` (prod folder) | Keys must live in the prod folder |

Using AWS federation (for example `aws-multicloud-trust-federation`)? Add `https://sts.amazonaws.com` to `allowed_workload_identity_issuers` and the AWS account IDs to `allowed_aws_accounts`. Without them the policy blocks those pools.

Limits to know: `gcp.resourceLocations` covers a subset of services and not global resources. Check the Google Cloud list of services that support it before relying on it for residency. Google offers managed versions of some constraints (`iam.managed.*`, `compute.managed.*`, `sql.managed.*`). This repository uses them where the constraint is a plain on/off switch and the classic constraint elsewhere.

## Cloud Identity groups

People get access through groups. Add people to the `members` of a group in `organization/terraform.tfvars`.

| Group | Roles |
|---|---|
| `gcp-organization-admins` | Organization Administrator, Folder Admin |
| `gcp-security-admins` | Organization Policy Administrator, Security Reviewer |
| `gcp-network-admins` | Network Admin in the environment folders |
| `gcp-platform-admins` | Browser at the organization, admin roles for the managed services in dev and test, Viewer in prod |
| `gcp-billing-admins` | Billing Account Administrator |
| `gcp-finops-viewers` | Billing Viewer, read access to the billing export |
| `gcp-auditors` | Security Reviewer, Logs Viewer, Monitoring Viewer |

No group holds Owner. Prod is read-only for people. For the first prod apply, set `prod_deploy_until` to an RFC 3339 time. `platform_admins` then hold the deploy roles in prod until that time, enforced by an IAM Condition. Remove the value afterwards.

Terraform needs an identity that can manage Cloud Identity groups. Sign in as a super administrator for the first apply, or give the executing account the Groups Admin role in the Admin console.

## Audit logs

Admin Activity logs are always on. The organization layer adds Data Access logs for IAM, KMS, Secret Manager, Security Token Service and Resource Manager across every project. Environment sinks route them to a log bucket and an archive bucket.

## Default roles

New organizations let every user in the domain create projects and billing accounts. Set `restrict_default_org_roles = true` to replace both grants with `gcp-organization-admins` and `gcp-billing-admins`. The bindings are authoritative, so apply them only after those groups have members.

## Billing and budgets

| Resource | Purpose |
|---|---|
| Budget per environment | Monthly amount for the environment project, alerts at 50, 80 and 100 percent of spend and 100 percent of forecast |
| Total budget | Same thresholds for the whole billing account |
| Email channels | `budget_alert_emails`, at most five. Billing administrators are notified by default |
| BigQuery dataset `billing_export` | Destination for the billing export, readable by `gcp-finops-viewers` |

Budgets alert, they do not stop spending. Switch the billing export on in the Billing console and select this dataset. The console is the only place to do it. The dataset location cannot be `africa-south1` because Cloud Billing export does not support it, so it defaults to `europe-west1`.

---

## 👤 Author

**Emmanuel Mulenga** — Multi-Cloud Engineer

[![LinkedIn](https://img.shields.io/badge/LinkedIn-emmanuel--mulenga-0A66C2?logo=linkedin&logoColor=white)](https://www.linkedin.com/in/emmanuel-mulenga)
[![GitHub](https://img.shields.io/badge/GitHub-e--mulenga-181717?logo=github&logoColor=white)](https://github.com/e-mulenga)

---
