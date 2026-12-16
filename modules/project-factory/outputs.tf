output "project_id" {
  description = "Project ID. Available only after the APIs are enabled."
  value       = google_project.this.project_id
  depends_on  = [google_project_service.this]
}

output "number" {
  description = "Project number."
  value       = google_project.this.number
  depends_on  = [google_project_service.this]
}

output "service_agents" {
  description = "Service agent IAM members keyed by API."
  value       = { for k, i in google_project_service_identity.this : k => "serviceAccount:${i.email}" }
}
