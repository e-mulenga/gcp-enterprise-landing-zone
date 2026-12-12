locals {
  scope_filter             = "protoPayload.resourceName:\"${var.name_prefix}\""
  audit_filter             = "logName:\"cloudaudit.googleapis.com\" AND ${local.scope_filter}"
  log_bucket_resource_path = startswith(var.log_bucket_id, "projects/") ? var.log_bucket_id : "projects/${var.project_id}/locations/${var.log_bucket_location}/buckets/${var.log_bucket_id}"

  log_alerts = {
    kms-key-destroy = {
      display     = "KMS key version scheduled for destruction"
      description = "A key version in this environment was scheduled for destruction."
      filter      = "protoPayload.methodName=\"google.cloud.kms.v1.KeyManagementService.DestroyCryptoKeyVersion\" AND ${local.scope_filter}"
    }
    firewall-change = {
      display     = "Firewall rule changed"
      description = "A firewall rule in this environment was created, changed or deleted."
      filter      = "resource.type=\"gce_firewall_rule\" AND protoPayload.methodName:(\"firewalls.insert\" OR \"firewalls.patch\" OR \"firewalls.delete\" OR \"firewalls.update\") AND ${local.scope_filter}"
    }
    sa-key-created = {
      display     = "Service account key created"
      description = "A service account key was created. Workload Identity Federation should make keys unnecessary."
      filter      = "protoPayload.methodName=\"google.iam.admin.v1.CreateServiceAccountKey\" AND protoPayload.resourceName:\"serviceAccounts/sa-\" AND protoPayload.resourceName:\"-${var.environment}@\""
    }
  }
}

resource "google_monitoring_notification_channel" "email" {
  for_each = var.notification_emails

  project      = var.project_id
  display_name = "${var.name_prefix} ${each.key}"
  type         = "email"
  labels = {
    email_address = each.value
  }
}

resource "google_monitoring_alert_policy" "log_match" {
  for_each = local.log_alerts

  project               = var.project_id
  display_name          = "${var.name_prefix} ${each.value.display}"
  combiner              = "OR"
  enabled               = true
  notification_channels = [for c in google_monitoring_notification_channel.email : c.id]
  user_labels           = var.labels

  documentation {
    content   = each.value.description
    mime_type = "text/markdown"
  }

  conditions {
    display_name = each.value.display

    condition_matched_log {
      filter = each.value.filter
    }
  }

  alert_strategy {
    notification_rate_limit {
      period = "3600s"
    }
  }
}

resource "google_monitoring_alert_policy" "nat_dropped" {
  count = var.nat_enabled ? 1 : 0

  project               = var.project_id
  display_name          = "${var.name_prefix} NAT dropped packets"
  combiner              = "OR"
  enabled               = true
  notification_channels = [for c in google_monitoring_notification_channel.email : c.id]
  user_labels           = var.labels

  documentation {
    content   = "Cloud NAT dropped outbound packets. Check port allocation and the number of connections."
    mime_type = "text/markdown"
  }

  conditions {
    display_name = "NAT dropped sent packets"

    condition_threshold {
      filter          = "resource.type=\"nat_gateway\" AND resource.labels.gateway_name=starts_with(\"${var.name_prefix}\") AND metric.type=\"router.googleapis.com/nat/dropped_sent_packets_count\""
      comparison      = "COMPARISON_GT"
      threshold_value = var.nat_dropped_packets_threshold
      duration        = "300s"

      aggregations {
        alignment_period     = "60s"
        per_series_aligner   = "ALIGN_RATE"
        cross_series_reducer = "REDUCE_SUM"
      }
    }
  }
}

resource "google_logging_project_sink" "audit_to_bucket" {
  project                = var.project_id
  name                   = "${var.name_prefix}-audit-to-logs"
  destination            = "logging.googleapis.com/${local.log_bucket_resource_path}"
  filter                 = local.audit_filter
  unique_writer_identity = true
}

resource "google_logging_project_sink" "audit_to_archive" {
  project                = var.project_id
  name                   = "${var.name_prefix}-audit-archive"
  destination            = "storage.googleapis.com/${var.archive_bucket_name}"
  filter                 = local.audit_filter
  unique_writer_identity = true
}

resource "google_project_iam_member" "bucket_writer" {
  count   = google_logging_project_sink.audit_to_bucket.writer_identity != "" ? 1 : 0
  project = var.project_id
  role    = "roles/logging.bucketWriter"
  member  = google_logging_project_sink.audit_to_bucket.writer_identity

  condition {
    title      = "${var.name_prefix}-log-bucket-only"
    expression = "resource.name.endsWith(\"${var.log_bucket_id}\")"
  }

  depends_on = [google_logging_project_sink.audit_to_bucket]
}

resource "google_storage_bucket_iam_member" "archive_writer" {
  bucket = var.archive_bucket_name
  role   = "roles/storage.objectCreator"
  member = google_logging_project_sink.audit_to_archive.writer_identity
}

resource "google_monitoring_dashboard" "overview" {
  project = var.project_id
  dashboard_json = jsonencode({
    displayName = "${var.name_prefix} overview"
    mosaicLayout = {
      columns = 12
      tiles = [
        {
          width  = 6
          height = 4
          widget = {
            title = "Log entries by severity"
            xyChart = {
              dataSets = [{
                plotType = "STACKED_BAR"
                timeSeriesQuery = {
                  timeSeriesFilter = {
                    filter = "metric.type=\"logging.googleapis.com/log_entry_count\" resource.type=\"global\""
                    aggregation = {
                      alignmentPeriod    = "300s"
                      perSeriesAligner   = "ALIGN_SUM"
                      crossSeriesReducer = "REDUCE_SUM"
                      groupByFields      = ["metric.label.severity"]
                    }
                  }
                }
              }]
            }
          }
        },
        {
          xPos   = 6
          width  = 6
          height = 4
          widget = {
            title = "NAT new connections"
            xyChart = {
              dataSets = [{
                plotType = "LINE"
                timeSeriesQuery = {
                  timeSeriesFilter = {
                    filter = "metric.type=\"router.googleapis.com/nat/new_connections_count\" resource.type=\"nat_gateway\""
                    aggregation = {
                      alignmentPeriod    = "300s"
                      perSeriesAligner   = "ALIGN_RATE"
                      crossSeriesReducer = "REDUCE_SUM"
                    }
                  }
                }
              }]
            }
          }
        },
      ]
    }
  })
}

moved {
  from = google_project_iam_member.bucket_writer[0]
  to   = google_project_iam_member.bucket_writer
}
