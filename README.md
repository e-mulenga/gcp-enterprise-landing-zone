# GCP Enterprise Landing Zone

A Terraform landing zone for a **single existing Google Cloud project**. It needs no organization, Cloud Identity, Workspace, folders or organization policies, so it works with a personal account and stays close to free-tier cost.

## What you get

| Area | Resources |
|---|---|
| Networking | Custom VPC, public and private subnets, optional recovery subnet, Private Google Access, Cloud Router and Cloud NAT, default-deny and allow firewall rules, flow logs |
| Security | KMS key ring and shared key (90-day rotation), Secret Manager containers, Data Access audit logs |
| Identity | Service accounts for Terraform, GitHub Actions and platform engineering, Workload Identity Federation pool and provider |
| Shared services | Artifact Registry, shared Cloud Storage bucket, log bucket, Monitoring scope |
| Monitoring | Log sinks, alert policies, email notification channels, dashboard |

## Layout

```text
bootstrap/                 Project-wide resources, run once: APIs, state bucket, audit config
environments/dev|test|prod Thin roots, one state each, call the landing-zone module
modules/landing-zone       Composes the modules below and builds the Outputs contract
modules/networking|security|identity|shared-services|monitoring
examples/                  consume-landing-zone, enterprise-adapter
docs/                      Architecture, deployment, remote state, migration, cost, AWS mapping
```

![Architecture](diagrams/architecture.png)

## Naming and labels

Resources are named `<name_prefix>-<environment>`, for example `citric-123456789012-org-dev-vpc`. The organization name `citric-123456789012-org` is a label, not a Google Cloud organization. Every resource that supports labels gets `environment`, `organization`, `managed_by`, `repository`, `owner` and `cost_center`.

The project keeps its existing ID `citric-123456789012`. The `citric-123456789012-org-{environment}` project convention is exposed in the outputs (`naming.project_name`) and becomes real project IDs when you move to one project per environment.

Regions: primary `africa-south1`, recovery `europe-west1`.

> **Environments share one project.** dev, test and prod are separated by names, state and service accounts. That is not a security boundary: the Terraform service accounts hold project-level admin roles.

## Encryption

dev and test use Google-managed keys to save cost. prod uses the shared customer-managed key (CMEK) on the shared bucket, Artifact Registry and Secret Manager, as compliance requires. The key ring and key exist in every environment so the output contract is stable. Override with `cmek_enabled`.

## Quick start

```bash
cp environments/common.tfvars.example environments/common.tfvars
cp bootstrap/terraform.tfvars.example bootstrap/terraform.tfvars
terraform -chdir=bootstrap init
terraform -chdir=bootstrap apply   # see docs/deployment.md
```

Then deploy `environments/dev`. The full order, backend setup and teardown are in [docs/deployment.md](docs/deployment.md).

## The output contract

Each environment exposes one output named `Outputs` with the sections `landing_zone`, `networking`, `security`, `identity`, `monitoring`, `shared_services` and `artifacts`.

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

Details: [docs/remote-state.md](docs/remote-state.md). A working consumer is in [examples/consume-landing-zone](examples/consume-landing-zone).

## Cost

Cloud NAT is billed per gateway hour and per GiB, so it is the largest fixed cost here. Set `enable_nat = false` while learning. Details and free-tier notes: [docs/cost.md](docs/cost.md).

## Testing

This repository is deployed and tested in the author's own environment before it is committed to GitHub. These checks apply to every change:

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
| [Architecture](docs/architecture.md) | Design, networking, security, identity |
| [Deployment](docs/deployment.md) | Order, first apply, pipeline, teardown |
| [Remote state](docs/remote-state.md) | Backend design and the contract |
| [Migration to enterprise](docs/migration-to-enterprise.md) | Moving from Lite to the enterprise landing zone |
| [Cost](docs/cost.md) | What costs money and how to reduce it |
| [AWS to GCP](docs/aws-to-gcp.md) | Concept mapping for AWS architects |

---

## 👤 Author

**Emmanuel Mulenga** — Multi-Cloud Engineer

- [![LinkedIn](https://img.shields.io/badge/LinkedIn-emmanuel--mulenga-0A66C2?logo=linkedin&logoColor=white)](https://www.linkedin.com/in/emmanuel-mulenga)
- [![GitHub](https://img.shields.io/badge/GitHub-e--mulenga-181717?logo=github&logoColor=white)](https://github.com/github_owner_id)

---
