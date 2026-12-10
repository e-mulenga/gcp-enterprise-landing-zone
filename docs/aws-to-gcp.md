# AWS to GCP for this repository

| AWS | GCP | Difference to remember |
|---|---|---|
| Account | Project | A project is the billing and IAM boundary. No organization is required. |
| Organization, OU | Organization, folder | Not used in Lite. |
| VPC (regional) | VPC (global) | Subnets are regional, the VPC spans regions. |
| Public and private subnets | Subnet plus Private Google Access, NAT | A subnet is "public" because instances carry external IPs, not because of a route table. |
| Internet gateway, NAT gateway | Default internet route, Cloud NAT with Cloud Router | NAT is a managed service attached to a router. |
| Security groups, NACLs | Firewall rules with network tags or service accounts | Stateful. Priority decides order. |
| SSM Session Manager | Identity-Aware Proxy TCP forwarding | Admin access without public SSH. |
| IAM role | Service account | Attach an identity to a resource. Impersonate with token creator. |
| GitHub OIDC provider and role | Workload Identity Federation pool and provider | `workloadIdentityUser` on a service account replaces the role trust policy. |
| KMS key | Cloud KMS key ring and key | Key rings cannot be deleted. |
| Secrets Manager | Secret Manager | Secrets have versions. Terraform creates only the container. |
| ECR | Artifact Registry | One service for many formats. |
| S3 | Cloud Storage | Uniform bucket-level access replaces ACLs. |
| CloudTrail | Cloud Audit Logs | Admin Activity is on. Data Access logs must be enabled. |
| CloudWatch Logs and Alarms | Cloud Logging and Monitoring | Log-based alerts match log entries directly. |
| Terraform S3 backend with DynamoDB lock | Terraform GCS backend | Locking is built in, no lock table. |


## 👤 Author

**Emmanuel Mulenga** — Multi-Cloud Engineer

[![LinkedIn](https://img.shields.io/badge/LinkedIn-emmanuel--mulenga-0A66C2?logo=linkedin&logoColor=white)](https://www.linkedin.com/in/emmanuel-mulenga)
[![GitHub](https://img.shields.io/badge/GitHub-e--mulenga-181717?logo=github&logoColor=white)](https://github.com/github_owner_id)

---
