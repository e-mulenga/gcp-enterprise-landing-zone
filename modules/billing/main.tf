# Google-managed encryption on purpose: the billing export holds cost data only, and the
# export has limits with customer-managed keys.
resource "google_bigquery_dataset" "export" {
  #checkov:skip=CKV_GCP_81:Google-managed encryption on purpose. The dataset holds cost data only and billing export has limits with customer-managed keys.

  project                    = var.project_id
  dataset_id                 = "billing_export"
  location                   = var.export_location
  description                = "Cloud Billing export. Switch the export on in the Billing console and point it at this dataset."
  delete_contents_on_destroy = false
  labels                     = var.labels
}

resource "google_bigquery_dataset_iam_member" "viewers" {
  for_each = toset(var.export_viewers)

  project    = var.project_id
  dataset_id = google_bigquery_dataset.export.dataset_id
  role       = "roles/bigquery.dataViewer"
  member     = each.value
}

resource "google_monitoring_notification_channel" "budget" {
  for_each = var.alert_emails

  project      = var.project_id
  display_name = "${var.name_prefix} budget ${each.key}"
  type         = "email"

  labels = {
    email_address = each.value
  }
}

resource "google_billing_budget" "this" {
  for_each = var.budgets

  billing_account = var.billing_account
  display_name    = "${var.name_prefix}-${each.key}"

  budget_filter {
    calendar_period        = "MONTH"
    projects               = each.value.project_numbers == null ? null : [for n in each.value.project_numbers : "projects/${n}"]
    credit_types_treatment = "INCLUDE_ALL_CREDITS"
  }

  amount {
    specified_amount {
      units = tostring(each.value.amount)
    }
  }

  dynamic "threshold_rules" {
    for_each = each.value.thresholds
    content {
      threshold_percent = threshold_rules.value
      spend_basis       = "CURRENT_SPEND"
    }
  }

  threshold_rules {
    threshold_percent = each.value.forecast_percent
    spend_basis       = "FORECASTED_SPEND"
  }

  all_updates_rule {
    monitoring_notification_channels = [for c in google_monitoring_notification_channel.budget : c.id]
    disable_default_iam_recipients   = false
  }
}
