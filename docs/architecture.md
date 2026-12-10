# Architecture

![Architecture](../diagrams/architecture.png)

## Layers

| Layer | Path | Holds | Applied |
|---|---|---|---|
| Bootstrap | `bootstrap/` | API enablement, state bucket, Data Access audit config | Once |
| Environment | `environments/dev`, `test`, `prod` | Everything else, one state per environment | Per environment |

Project-wide resources that exist only once (APIs, audit config, state bucket) live in bootstrap so three environments never fight over them.

## Networking

![Network](../diagrams/network.png)

- Custom VPC, global routing, no auto subnets.
- Public subnet, private subnet and an optional private recovery subnet in `europe-west1`. A null `dr_private_cidr` skips the recovery subnet.
- Private Google Access on every subnet. Flow logs at 10 percent sampling.
- Cloud NAT serves the private subnet only. Disable it with `enable_nat = false`.
- Firewall: default deny ingress (logged), allow internal, allow SSH and RDP from Identity-Aware Proxy only, allow load balancer health checks for tag `allow-health-checks`, and HTTPS from the internet for tag `public-web`.

Address plan (matches the enterprise plan so a later move needs no renumbering):

| Environment | Public | Private | Recovery private |
|---|---|---|---|
| dev | 10.16.0.0/24 | 10.16.4.0/22 | 10.18.0.0/22 |
| test | 10.20.0.0/24 | 10.20.4.0/22 | 10.22.0.0/22 |
| prod | 10.24.0.0/24 | 10.24.4.0/22 | 10.26.0.0/22 |

## Security

- KMS key ring and one shared key per environment, rotated every 90 days. Key rings cannot be deleted. After a destroy, set `key_ring_suffix` to redeploy.
- CMEK is used by the shared bucket, Artifact Registry and Secret Manager in prod only. Service agents get `cryptoKeyEncrypterDecrypter` on the key.
- Secret Manager: Terraform creates secret containers from `secret_names`. It never stores values. Add versions with `gcloud secrets versions add`.
- The log bucket is not CMEK-encrypted because that cannot be changed later.
- Data Access audit logs for KMS, Secret Manager, IAM and Security Token Service. Admin Activity logs are always on.

## Identity

| Service account | Purpose | Roles |
|---|---|---|
| `sa-tf-<env>` | Runs Terraform | Admin roles for the managed services, `projectIamAdmin` |
| `sa-gha-<env>` | Application pipelines | Artifact Registry writer, log writer, shared bucket object user, state reader |
| `sa-platform-<env>` | People doing platform work | Viewer, monitoring editor, Artifact Registry reader, log viewer |

GitHub Actions authenticates with Workload Identity Federation, so no keys exist. The provider accepts only your GitHub owner (and numeric owner ID when set). Each entry in `github_repositories` can impersonate `sa-gha-<env>`. Entries with `deploy = true` can also impersonate `sa-tf-<env>`.

## Monitoring

- Sinks: audit logs to a log bucket and to the shared bucket as an archive. Filters match this environment's resource names.
- Alerts: KMS key version destruction, firewall changes, service account key creation, NAT dropped packets.
- Notification channels are email placeholders from `notification_emails`. Replace `ops@example.com` with a real address.
- A small dashboard shows log volume and NAT connections.
- The Monitoring workspace is the project's own metrics scope, so no resource is needed. The output points to it.

## Known limits

- One project means one trust boundary. Environment separation is by naming, state and service accounts only.
- Audit sinks filter on resource names. Events whose resource name does not contain the environment name are not routed.
- Confirm that `africa-south1` supports log buckets before the first apply. If not, set `log_bucket_location`.


## 👤 Author

**Emmanuel Mulenga** — Multi-Cloud Engineer

[![LinkedIn](https://img.shields.io/badge/LinkedIn-emmanuel--mulenga-0A66C2?logo=linkedin&logoColor=white)](https://www.linkedin.com/in/emmanuel-mulenga)
[![GitHub](https://img.shields.io/badge/GitHub-e--mulenga-181717?logo=github&logoColor=white)](https://github.com/github_owner_id)

---
