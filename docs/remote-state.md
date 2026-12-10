# Remote state and the output contract

## Backend design

One bucket, `<project_id>-tfstate`, versioned, uniform access, public access prevention enforced. One prefix per root:

| Root | Prefix |
|---|---|
| bootstrap | `gcp-enterprise-landing-zone/bootstrap` |
| dev | `gcp-enterprise-landing-zone/dev` |
| test | `gcp-enterprise-landing-zone/test` |
| prod | `gcp-enterprise-landing-zone/prod` |

Environment roots declare an empty `backend "gcs" {}` and receive bucket and prefix from `backend.hcl`, so no names are hard-coded. Each environment reads `foundation` from the bootstrap state.

## Contract

Each environment exposes `Outputs`. Consumers read it from remote state:

```hcl
data "terraform_remote_state" "landing_zone" {
  backend = "gcs"
  config = {
    bucket = "citric-123456789012-tfstate"
    prefix = "gcp-enterprise-landing-zone/dev"
  }
}
```

then use `data.terraform_remote_state.landing_zone.outputs.Outputs.networking.vpc_id`.

| Section | Keys |
|---|---|
| `landing_zone` | schema_version, tier, project_id, project_number, environment, naming, regions, labels, state |
| `networking` | vpc_id, vpc_name, vpc_self_link, subnet_ids, subnet_names, private_subnet_names, public_subnet_names, subnets, router_name, nat_name |
| `security` | kms_key_ring_id, kms_key_id, kms_key_self_link, cmek_enabled, secret_manager_project_id, secret_ids, audit_log_services, service_account_emails |
| `identity` | terraform_sa_email, github_actions_sa_email, platform_sa_email, service_account_emails, workload_identity_pool, workload_identity_provider, github_repository_bindings |
| `monitoring` | log_sink_names, monitoring_alerts, notification_channels, dashboard_id |
| `shared_services` | shared_bucket_name, shared_bucket_url, log_bucket_id, artifact_registry_repository, monitoring_workspace |
| `artifacts` | artifact_registry_repository, url |

`tier` is `lite` here and `enterprise` in the adapter. Consumers should check `schema_version` and ignore keys they do not know. Only add keys. Renaming or removing one needs a new `schema_version`.

## Access for consumers

Give downstream service accounts read access with `state_reader_members` in bootstrap. They need `roles/storage.objectViewer` on the state bucket and nothing else.

The state holds no secrets by design, but outputs reveal your resource names and service account emails. Keep the bucket private.


## 👤 Author

**Emmanuel Mulenga** — Multi-Cloud Engineer

[![LinkedIn](https://img.shields.io/badge/LinkedIn-emmanuel--mulenga-0A66C2?logo=linkedin&logoColor=white)](https://www.linkedin.com/in/emmanuel-mulenga)
[![GitHub](https://img.shields.io/badge/GitHub-e--mulenga-181717?logo=github&logoColor=white)](https://github.com/github_owner_id)

---
