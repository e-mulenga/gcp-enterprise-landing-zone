# Security

Security comes first in this design. Each control below has a place in the code and a way to check it.

## Principles

| Principle | How it is applied |
|---|---|
| Identity first | Groups for people, service accounts for workloads, Workload Identity Federation for CI. No keys |
| Least privilege | No Owner. Roles are scoped to folders or projects. Prod is read-only for people |
| Guardrails before workloads | Organization policies are applied before environment projects are created |
| Private by default | No default network, no external IPs, Private Google Access, default-deny firewall, IAP for administration |
| Encryption | Google-managed keys in dev and test. Customer-managed keys in prod, enforced by policy |
| Audit everything | Data Access logs on identity and key services, sinks to a log bucket and an archive |
| Safe rollout | Dry-run policies, deletion protection, time-boxed IAM Conditions |

## Control matrix

| Threat | Control |
|---|---|
| Leaked service account key | Key creation and upload blocked by organization policy |
| Public data exposure | Public access prevention, uniform bucket-level access, no public Cloud SQL IPs, domain-restricted sharing |
| Foreign identity gets access | Only your customer ID can hold roles. Pools trust named issuers only |
| Stolen CI token | Provider condition on your GitHub owner and owner ID, per-repository bindings, optional GitHub environment binding |
| Standing admin access to prod | Prod is read-only. Deploy window uses an IAM Condition with an expiry |
| Rogue project or billing account | Creator roles restricted to groups when `restrict_default_org_roles` is true |
| Data in the wrong country | Resource location policy for `africa-south1` and `europe-west1` |
| Unencrypted prod data | `gcp.restrictNonCmekServices` on the prod folder |
| Silent changes | Alerts for key destruction, firewall changes and service account key creation |
| Cost shock | Budgets per environment and in total |

## Things Terraform cannot do for you

Do these in the Admin console once the organization exists:

- Enforce 2-Step Verification for all users, with security keys for administrators.
- Keep two or three super administrator accounts. Use them for setup and recovery only, not daily work.
- Turn on the billing export to BigQuery.

## Rollout

1. Set `policy_dry_run = true` and apply `organization/`.
2. Check the audit logs for dry-run violations. Fix workloads or adjust `allowed_locations`, `allowed_workload_identity_issuers` and `cmek_required_services`.
3. Set `policy_dry_run = false` and apply again.
4. Add people to the groups, then set `restrict_default_org_roles = true`.

## Well-Architected mapping

The [Google Cloud Well-Architected Framework](https://docs.cloud.google.com/architecture/framework) has six pillars.

| Pillar | Where it shows up |
|---|---|
| Security, privacy and compliance | Everything above, plus CMEK in prod and the residency policy |
| Operational excellence | Terraform only, remote state, CI checks, one contract for consumers, alerts and dashboard |
| Reliability | Recovery subnet in `europe-west1`, versioned state bucket, deletion protection |
| Cost optimization | Free organization services, NAT off in dev and test, budgets, log retention and sampling controls |
| Performance optimization | Regional primary placement, global VPC routing, Private Google Access |
| Sustainability | Small footprint, lifecycle rules, no idle compute |

The framework also has an AI and ML perspective. It applies to the downstream repositories, which consume this landing zone.

---

## 👤 Author

**Emmanuel Mulenga** — Multi-Cloud Engineer

[![LinkedIn](https://img.shields.io/badge/LinkedIn-emmanuel--mulenga-0A66C2?logo=linkedin&logoColor=white)](https://www.linkedin.com/in/emmanuel-mulenga)
[![GitHub](https://img.shields.io/badge/GitHub-e--mulenga-181717?logo=github&logoColor=white)](https://github.com/e-mulenga)

---
