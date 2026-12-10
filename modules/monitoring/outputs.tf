output "log_sink_names" {
  description = "Logging sink names."
  value = [
    google_logging_project_sink.audit_to_bucket.name,
    google_logging_project_sink.audit_to_archive.name,
  ]
}

output "monitoring_alerts" {
  description = "Alert policy IDs keyed by short name."
  value = merge(
    { for k, a in google_monitoring_alert_policy.log_match : k => a.id },
    { for a in google_monitoring_alert_policy.nat_dropped : "nat-dropped" => a.id },
  )
}

output "notification_channels" {
  description = "Notification channel IDs keyed by short name."
  value       = { for k, c in google_monitoring_notification_channel.email : k => c.id }
}

output "dashboard_id" {
  description = "Dashboard ID."
  value       = google_monitoring_dashboard.overview.id
}
