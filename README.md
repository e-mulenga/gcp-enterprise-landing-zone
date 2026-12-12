# GCP Enterprise Landing Zone

A security-first Terraform landing zone for Google Cloud. It runs in two modes from the same code:

- **Organization mode:** a Cloud Identity (Free) organization with folders, one project per environment, organization policies, group-based IAM and billing budgets.
- **Single project mode:** everything inside one existing project, for learning without an organization.

Both modes expose the same `Outputs` contract, so downstream repositories do not change when you move from one mode to the other.

## What you get

| Area | Resources |
|---|---|
| Resource Manager | Folders (`common`, `dev`, `test`, `prod`), one project per environment with no default network, billing linked |
| Organization policies | 17 guardrails: no service account keys, no external IPs, OS Login, shielded VMs, uniform buckets, public access prevention, domain-restricted sharing, trusted identity providers, resource locations, and customer-managed keys required in prod |
| Cloud Identity (Free) | Security groups for organization, security, network, platform, billing, FinOps and audit roles |
| IAM | Group-based roles at organization, folder and billing account level, IAM Conditions for time-boxed prod access, organization-wide Data Access audit logs, Workload Identity Federation for GitHub Actions |
| Billing and budgets | Monthly budget per environment and in total with email alerts, BigQuery dataset for the billing export |
| Networking | Custom VPC, public and private subnets, recovery subnet, Private Google Access, Cloud Router and Cloud NAT, default-deny firewall, flow logs |
| Security | Customer-managed KMS key in prod, Google-managed keys in dev and test, Secret Manager containers |
| Shared services | Artifact Registry, shared bucket, log bucket, Monitoring scope |
| Monitoring | Log sinks, alert policies, email notification channels, dashboard |

## Layout

```text
bootstrap/                 Project-wide resources, run once: APIs, state bucket, audit config
organization/              Organization layer: folders, policies, groups, IAM, projects, budgets
environments/dev|test|prod Thin roots, one state each, call the landing-zone module
modules/landing-zone       Composes the environment modules and builds the Outputs contract
modules/networking|security|identity|shared-services|monitoring
modules/folders|projects|org-policies|cloud-identity|org-iam|billing
examples/                  consume-landing-zone, consume-organization
docs/                      Architecture, governance, security, deployment, remote state, migration, cost, AWS mapping
```

![Architecture](diagrams/architecture.png)

![Resource hierarchy](diagrams/hierarchy.png)

## Security first

Every design choice starts from the security controls in [docs/security.md](docs/security.md):

- **Identity first:** people reach resources through groups only. No service account keys exist or can be created. GitHub Actions uses Workload Identity Federation, limited to your GitHub owner.
- **Guardrails before workloads:** organization policies are applied before projects exist. Roll them out as dry runs first with `policy_dry_run = true`.
- **Least privilege:** no Owner role anywhere. Prod is read-only for people. The prod service account deploys through an approved pipeline, or a group deploys inside a time window set with an IAM Condition.
- **Private by default:** custom networks only, no default network, no external IPs on VMs, Google APIs reached privately.
- **Encryption:** Google-managed keys in dev and test for cost. Customer-managed keys in prod for compliance, enforced by organization policy so a prod resource without one cannot be created.
- **Audit everywhere:** Admin Activity logs always, Data Access logs for IAM, KMS, Secret Manager and Security Token Service across the organization, sinks to a log bucket and an archive.

The design follows the [Google Cloud Well-Architected Framework](https://docs.cloud.google.com/architecture/framework) and its security pillar. The mapping is in [docs/security.md](docs/security.md).

## Naming and labels

Resources are named `<name_prefix>-<environment>`, for example `citric-123456789012-org-dev-vpc`. In organization mode the environment project is `<name_prefix>-<environment>` too. Every resource that supports labels gets `environment`, `organization`, `managed_by`, `repository`, `owner` and `cost_center`.

Regions: primary `africa-south1`, recovery `europe-west1`.

## Encryption

`kms_strategy` is set per environment. dev and test use `google-managed`. prod uses `customer-managed` and the landing zone module rejects anything else for prod. In organization mode the `gcp.restrictNonCmekServices` policy on the prod folder also requires customer-managed keys for storage, Artifact Registry, Secret Manager, BigQuery and Compute, and `gcp.restrictCmekCryptoKeyProjects` keeps the keys inside the prod folder.

## Quick start

```bash
cp environments/common.tfvars.example environments/common.tfvars
cp bootstrap/terraform.tfvars.example bootstrap/terraform.tfvars
terraform -chdir=bootstrap init
terraform -chdir=bootstrap apply   # see docs/deployment.md
```

Then apply `organization/`, followed by `environments/dev`, `test` and `prod`. Order, backends and teardown are in [docs/deployment.md](docs/deployment.md). To stay in single project mode, skip `organization/` and leave `use_organization = false`.

## The output contract

Each environment exposes one output named `Outputs` with the sections `landing_zone`, `networking`, `security`, `identity`, `monitoring`, `shared_services`, `governance` and `artifacts`.

```hcl
data "terraform_remote_state" "landing_zone" {
  backend = "gcs"
  config = {
    bucket = "citric-123456789012-tfstate"
    prefix = "gcp-enterprise-landing-zone/dev"
  }
}

locals {
  lz = data.terraform_remote_state.landing_zone.outputs.Outputs
}
```

`governance` is new and `null` in single project mode. Existing consumers keep working because keys were only added. Details: [docs/remote-state.md](docs/remote-state.md). Working consumers are in [examples/consume-landing-zone](examples/consume-landing-zone) and [examples/consume-organization](examples/consume-organization).

## Cost

The organization services are free: Resource Manager, organization policies, IAM, Cloud Identity Free and budgets. Cloud NAT is the largest fixed cost, so dev and test default to `enable_nat = false`. Details: [docs/cost.md](docs/cost.md).

## Testing

This repository is deployed and tested in my own environment before it is committed to GitHub. These checks apply to every change:

```bash
terraform fmt -check -recursive
for d in bootstrap environments/dev environments/test environments/prod; do
  terraform -chdir=$d init -backend=false && terraform -chdir=$d validate
done
tflint --recursive --config "$(pwd)/.tflint.hcl"
checkov -d . --framework terraform
```

The same checks run in `.github/workflows/ci.yml`.

## Documentation

| Document | Content |
|---|---|
| [Architecture](docs/architecture.md) | Layers, networking, identity, monitoring |
| [Governance](docs/governance.md) | Hierarchy, organization policies, groups, IAM, billing |
| [Security](docs/security.md) | Controls, rollout, Well-Architected mapping |
| [Deployment](docs/deployment.md) | Order, first apply, pipeline, teardown |
| [Remote state](docs/remote-state.md) | Backend design and the contract |
| [Migration to organization mode](docs/migration-to-organization.md) | Moving from one project to the hierarchy |
| [Cost](docs/cost.md) | What costs money and how to reduce it |
| [AWS to GCP](docs/aws-to-gcp.md) | Concept mapping for AWS architects |

---

## 👤 Author

**Emmanuel Mulenga** — Multi-Cloud Engineer

- [![LinkedIn](https://img.shields.io/badge/LinkedIn-emmanuel--mulenga-0A66C2?logo=linkedin&logoColor=white)](https://www.linkedin.com/in/emmanuel-mulenga)
- [![GitHub](https://img.shields.io/badge/GitHub-e--mulenga-181717?logo=github&logoColor=white)](https://github.com/github_owner_id)

---
