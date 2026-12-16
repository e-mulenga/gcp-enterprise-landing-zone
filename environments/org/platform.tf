module "shared_services" {
  source = "../../modules/shared-services"

  project_id  = module.projects["cicd"].project_id
  region      = var.primary_region
  dr_region   = var.dr_region
  name_suffix = "${var.prefix}-${var.project_suffix}"
  labels      = merge(var.labels, { environment = "shared" })

  kms_keys = {
    primary = module.security.kms_key_ids["primary/artifact-registry"]
    dr      = module.security.kms_key_ids["dr/artifact-registry"]
  }

  reader_members = merge(
    { developers = module.iam.group_members["developers"] },
    { for ci in var.artifact_readers : "ci-${ci}" => "serviceAccount:${module.iam.ci_service_accounts[ci]}" },
  )

  writer_members = {
    for ci in var.artifact_writers : "ci-${ci}" => "serviceAccount:${module.iam.ci_service_accounts[ci]}"
  }
}
