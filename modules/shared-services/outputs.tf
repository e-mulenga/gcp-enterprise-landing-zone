output "artifact_registry_repository" {
  description = "Artifact Registry repository details."
  value = {
    id          = google_artifact_registry_repository.docker.id
    name        = google_artifact_registry_repository.docker.repository_id
    location    = google_artifact_registry_repository.docker.location
    url         = "${google_artifact_registry_repository.docker.location}-docker.pkg.dev/${var.project_id}/${google_artifact_registry_repository.docker.repository_id}"
    cmek_in_use = local.kms_key != null
  }
}

output "shared_bucket_name" {
  description = "Shared bucket name."
  value       = google_storage_bucket.shared.name
}

output "shared_bucket_url" {
  description = "Shared bucket gs:// URL."
  value       = google_storage_bucket.shared.url
}

output "log_bucket_id" {
  description = "Log bucket ID."
  value       = google_logging_project_bucket_config.logs.id
}

output "log_bucket_name" {
  description = "Log bucket resource name, used as a sink destination path."
  value       = google_logging_project_bucket_config.logs.id
}

output "monitoring_workspace" {
  description = "Cloud Monitoring metrics scope. The project's own scope is the workspace, so no resource is created."
  value = {
    scope       = "locations/global/metricsScopes/${var.project_id}"
    project_id  = var.project_id
    console_url = "https://console.cloud.google.com/monitoring?project=${var.project_id}"
  }
}
