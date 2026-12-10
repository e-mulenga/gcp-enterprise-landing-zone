# Cost notes

Prices change. Check the Google Cloud pricing pages and the billing console before relying on any figure here.

| Item | Behavior | How to reduce |
|---|---|---|
| Cloud NAT | Billed per gateway hour and per GiB processed. Largest fixed cost. | `enable_nat = false` while learning. Private Google Access still reaches Google APIs. |
| Cloud Storage | Free tier applies only to specific US regions, not `africa-south1`. Small buckets cost cents. | Keep lifecycle rules, avoid large objects. |
| Cloud KMS | Billed per key version per month plus operations. One key per environment. | Applies to every environment because the key always exists. |
| Secret Manager | Billed per active secret version. | Create only the secrets you need. |
| Logging | Ingestion beyond the free allowance is billed. Flow logs and firewall logs add volume. | Lower `flow_log_sampling`, keep `log_retention_days` short. |
| Artifact Registry | Storage beyond the free allowance is billed. | Untagged images are deleted after 14 days. |
| Monitoring | Alert policies and the dashboard are free at this scale. Metrics beyond the free allowance are billed. | None needed. |
| Compute | None created by this repository. | Example VM is optional. |

Set a budget alert on the project in the billing console before the first apply. A budget is not managed here because creating one needs a billing account role that a project owner may not have.

---
