# Consume the organization layer

Reads the `organization` output from remote state. Use it as the pattern for repositories that need the folders, projects, groups or billing export dataset, for example `gcp-finops-dashboard`.

```bash
terraform init
terraform plan -var state_bucket=citric-123456789012-tfstate
```

The identity running this needs `roles/storage.objectViewer` on the state bucket. Add it with `state_reader_members` in `bootstrap/terraform.tfvars`.

---

## 👤 Author

**Emmanuel Mulenga** — Multi-Cloud Engineer

[![LinkedIn](https://img.shields.io/badge/LinkedIn-emmanuel--mulenga-0A66C2?logo=linkedin&logoColor=white)](https://www.linkedin.com/in/emmanuel-mulenga)
[![GitHub](https://img.shields.io/badge/GitHub-e--mulenga-181717?logo=github&logoColor=white)](https://github.com/e-mulenga)

---
