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

output "alert_catalogue" {
  description = "Every alert policy this Landing Zone creates, by short name: id, display_name, kind, scope, description. Other repositories read this and create no alert policies."
  value = merge(
    {
      for k, a in google_monitoring_alert_policy.log_match : k => {
        id           = a.id
        display_name = a.display_name
        kind         = "log-match"
        scope        = merge(local.platform_log_alerts, local.shared_log_alerts, local.federation_log_alerts)[k].scope
        description  = merge(local.platform_log_alerts, local.shared_log_alerts, local.federation_log_alerts)[k].description
      }
    },
    {
      for a in google_monitoring_alert_policy.nat_dropped : "nat-dropped" => {
        id           = a.id
        display_name = a.display_name
        kind         = "metric-threshold"
        scope        = "every Cloud NAT gateway in this project"
        description  = "Cloud NAT dropped outbound packets (port or address exhaustion)."
      }
    },
  )
}

output "alert_inventory" {
  description = "How many alert policies exist, so the project quota can be watched."
  value = {
    total = length(google_monitoring_alert_policy.log_match) + length(google_monitoring_alert_policy.nat_dropped)
  }
}

output "federation_sa_prefix" {
  description = "Service account prefix the federation alerts watch (<prefix>-<role>). The trust federation repository must use the same prefix."
  value       = var.federation_sa_prefix
}
