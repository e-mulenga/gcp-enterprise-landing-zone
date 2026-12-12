output "ids" {
  description = "Folder resource names (folders/123) keyed by short name."
  value       = { for k, f in google_folder.this : k => f.name }
}

output "numeric_ids" {
  description = "Numeric folder IDs keyed by short name."
  value       = { for k, f in google_folder.this : k => f.folder_id }
}
