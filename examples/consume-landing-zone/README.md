# Consume the landing zone

A minimal root that reads the `Outputs` contract from remote state and creates one private virtual machine. Use it as the pattern for `gcp-serverless-inventory-management`, `gcp-finops-dashboard`, `gcp-devsecops-pipeline` and `gcp-rag-assistant`.

```bash
terraform init
terraform plan -var state_bucket=citric-plexus-420414-tfstate -var environment=dev
```

The identity running this needs `roles/storage.objectViewer` on the state bucket. Add it with `state_reader_members` in `bootstrap/terraform.tfvars`.

The instance is a pattern, not part of the landing zone.

---

## 👤 Author

**Emmanuel Mulenga** — Multi-Cloud Engineer

- [![LinkedIn](https://img.shields.io/badge/LinkedIn-emmanuel--mulenga-0A66C2?logo=linkedin&logoColor=white)](https://www.linkedin.com/in/emmanuel-mulenga)
- [![GitHub](https://img.shields.io/badge/GitHub-e--mulenga-181717?logo=github&logoColor=white)](https://github.com/github_owner_id)

---
