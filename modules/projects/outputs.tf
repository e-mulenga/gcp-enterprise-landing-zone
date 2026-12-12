output "projects" {
  description = "Project IDs and numbers keyed by short name. Waits for the APIs to be enabled."
  value = {
    for k, p in google_project.this : k => {
      id     = p.project_id
      number = p.number
      name   = p.name
    }
  }
  depends_on = [google_project_service.this]
}
