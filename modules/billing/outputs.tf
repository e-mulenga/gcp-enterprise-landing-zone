output "budget_ids" {
  description = "Budget IDs keyed by short name."
  value       = { for k, b in google_billing_budget.this : k => b.id }
}

output "export_dataset" {
  description = "Dataset that receives the billing export once it is switched on in the console."
  value = {
    project_id = var.project_id
    dataset_id = google_bigquery_dataset.export.dataset_id
    location   = google_bigquery_dataset.export.location
  }
}

output "notification_channels" {
  description = "Budget alert channel IDs keyed by short name."
  value       = { for k, c in google_monitoring_notification_channel.budget : k => c.id }
}
