output "central_bucket_id" {
  description = "Central log bucket resource ID."
  value       = google_logging_project_bucket_config.central.id
}

output "archive_buckets" {
  description = "Audit archive bucket names."
  value       = { for k, b in google_storage_bucket.archive : k => b.name }
}

output "siem_topic_id" {
  description = "Pub/Sub topic carrying audit logs, when enabled."
  value       = one(google_pubsub_topic.siem[*].id)
}

output "log_views" {
  description = "Log view resource IDs."
  value       = { for k, v in google_logging_log_view.this : k => v.id }
}
