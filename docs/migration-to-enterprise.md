# Migration from Lite to Enterprise

![Migration](../diagrams/migration.png)

Downstream repositories depend on the `Outputs` contract, not on where it comes from. Migration therefore replaces the producer and leaves consumers alone.

## Prerequisites

- A Google Cloud organization (Cloud Identity or Workspace)
- The enterprise landing zone deployed ([gcp-enterprise-landing-zone](https://github.com/github_owner_id/gcp-enterprise-landing-zone))

## Steps

1. **Deploy the enterprise landing zone** in the organization. It creates one project per workload per environment.
2. **Map project names.** The `citric-123456789012-org-{environment}` convention already appears as `Outputs.landing_zone.naming.project_name`.
3. **Run the adapter** in `examples/enterprise-adapter`. It reads enterprise remote state and emits the same `Outputs` shape. Publish it with prefix `gcp-enterprise-landing-zone/<env>` or point consumers at the adapter's state.
4. **Move workloads.** For each downstream repository, create resources in the enterprise service project. Because they read `Outputs`, only the state location changes.
5. **Move data.** Copy the shared bucket and Artifact Registry images to the new project, and recreate secrets (values are not in Terraform).
6. **Retire Lite.** Run `terraform destroy` per environment, then bootstrap.

## What maps to what

| Lite | Enterprise |
|---|---|
| Single project | Folders, host project, service projects |
| Project-level audit config and sinks | Organization sinks |
| Per-environment key in one ring | Keys in a central KMS project, prod only |
| Workload Identity pool per environment | Pool in the seed project with per-environment service accounts |
| Firewall rules | Firewall policies plus hierarchical policies |
| `Outputs` | `landing_zone` outputs, wrapped by the adapter |

## Not provided by the adapter

Fields the enterprise design does not expose as one value are `null`: Lite-specific identities, shared bucket, log bucket and dashboard. Add them from enterprise state if a consumer needs them.

## Checks before cutover

- Consumers plan cleanly against the adapter state.
- No consumer reads a `null` field it needs.
- Firewall and IAM differences are reviewed.


## 👤 Author

**Emmanuel Mulenga** — Multi-Cloud Engineer

[![LinkedIn](https://img.shields.io/badge/LinkedIn-emmanuel--mulenga-0A66C2?logo=linkedin&logoColor=white)](https://www.linkedin.com/in/emmanuel-mulenga)
[![GitHub](https://img.shields.io/badge/GitHub-e--mulenga-181717?logo=github&logoColor=white)](https://github.com/github_owner_id)

---
