# Deployment

## Order

1. Bootstrap
2. dev
3. test
4. prod

## Prerequisites

- Terraform 1.16 or later
- `gcloud` signed in with Owner or equivalent on the project
- `gcloud auth application-default login`

## 1. Bootstrap

Terraform needs two APIs before it can enable the rest:

```bash
gcloud services enable cloudresourcemanager.googleapis.com serviceusage.googleapis.com --project citric-plexus-420414
```

```bash
cp bootstrap/terraform.tfvars.example bootstrap/terraform.tfvars
terraform -chdir=bootstrap init
terraform -chdir=bootstrap apply
```

The state bucket does not exist yet, so bootstrap starts with local state. Move it into the bucket:

```bash
cp bootstrap/backend.tf.example bootstrap/backend.tf
terraform -chdir=bootstrap init -migrate-state
```

## 2. An environment

```bash
cp environments/common.tfvars.example environments/common.tfvars
cp environments/dev/terraform.tfvars.example environments/dev/terraform.tfvars
cp environments/dev/backend.hcl.example environments/dev/backend.hcl

cd environments/dev
terraform init -backend-config=backend.hcl
terraform plan -var-file=../common.tfvars
terraform apply -var-file=../common.tfvars
```

Edit the copied files first: your GitHub owner, email address for alerts and `platform_admin_members`.

Repeat for `test` and `prod`. Apply prod last. It enables CMEK by default.

## 3. Impersonation (optional)

After the first apply you can stop using your own credentials for Terraform:

```bash
gcloud auth application-default login --impersonate-service-account=sa-tf-dev@citric-plexus-420414.iam.gserviceaccount.com
```

Your user needs `roles/iam.serviceAccountTokenCreator` on that service account.

## 4. GitHub Actions

Set repository variables `GCP_PROJECT_ID`, `TF_STATE_BUCKET` and `WIF_PROVIDERS` (JSON such as `{"dev":"<provider>","test":"<provider>","prod":"<provider>"}` using the `workload_identity_provider` outputs). Set secrets `LZ_COMMON_TFVARS`, `LZ_DEV_TFVARS`, `LZ_TEST_TFVARS` and `LZ_PROD_TFVARS` to the contents of the tfvars files. Create GitHub environments `dev`, `test` and `prod`, and add required reviewers to `prod`. Run the `deploy` workflow manually.

## Teardown

```bash
terraform destroy -var-file=../common.tfvars     # per environment, prod first
terraform -chdir=bootstrap destroy               # last, after emptying the state bucket
```

The key ring is not deleted. See [architecture](architecture.md).


## 👤 Author

**Emmanuel Mulenga** — Multi-Cloud Engineer

[![LinkedIn](https://img.shields.io/badge/LinkedIn-emmanuel--mulenga-0A66C2?logo=linkedin&logoColor=white)](https://www.linkedin.com/in/emmanuel-mulenga)
[![GitHub](https://img.shields.io/badge/GitHub-e--mulenga-181717?logo=github&logoColor=white)](https://github.com/github_owner_id)

---
