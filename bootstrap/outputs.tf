output "foundation" {
  description = "Project-wide values read by the environment roots."
  value = {
    schema_version     = "1"
    project_id         = var.project_id
    project_number     = data.google_project.this.number
    region             = var.region
    state_bucket       = google_storage_bucket.state.name
    audit_log_services = sort(var.audit_log_services)
    kms_strategy       = var.kms_strategy
  }
}
