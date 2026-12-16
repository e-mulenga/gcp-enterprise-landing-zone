locals {
  scope_filter             = "protoPayload.resourceName:\"${var.name_prefix}\""
  audit_filter             = "logName:\"cloudaudit.googleapis.com\" AND ${local.scope_filter}"
  log_bucket_resource_path = startswith(var.log_bucket_id, "projects/") ? var.log_bucket_id : "projects/${var.project_id}/locations/${var.log_bucket_location}/buckets/${var.log_bucket_id}"

  platform_log_alerts = {
    kms-key-destroy = {
      display     = "KMS key version scheduled for destruction"
      description = "A key version in this environment was scheduled for destruction."
      filter      = "protoPayload.methodName=\"google.cloud.kms.v1.KeyManagementService.DestroyCryptoKeyVersion\" AND ${local.scope_filter}"
      scope       = "Cloud KMS key versions of this environment"
    }
    firewall-change = {
      display     = "Firewall rule changed"
      description = "A firewall rule in this environment was created, changed or deleted."
      filter      = "resource.type=\"gce_firewall_rule\" AND protoPayload.methodName:(\"firewalls.insert\" OR \"firewalls.patch\" OR \"firewalls.delete\" OR \"firewalls.update\") AND ${local.scope_filter}"
      scope       = "Firewall rules of this environment"
    }
    sa-key-created = {
      display     = "Service account key created"
      description = "A service account key was created. Workload Identity Federation should make keys unnecessary."
      filter      = "protoPayload.methodName=\"google.iam.admin.v1.CreateServiceAccountKey\" AND protoPayload.resourceName:\"serviceAccounts/sa-\" AND protoPayload.resourceName:\"-${var.environment}@\""
      scope       = "Landing Zone service accounts of this environment"
    }
  }

  # Shared catalogue: other repositories read these from the Landing Zone outputs and create no alert policies.
  shared_log_alerts = var.enable_shared_alerts ? {
    gke-container-errors = {
      display     = "GKE container errors"
      description = "A container on a GKE cluster in this project logged an error (severity ERROR or higher). Look at the workload logs of the cluster named in the alert."
      filter      = "resource.type=\"k8s_container\" AND severity>=ERROR"
      scope       = "every GKE container in this project"
    }
  } : {}

  federation_log_alerts = var.enable_federation_alerts ? {
    sts-exchange-failed = {
      display     = "STS token exchange failed"
      description = "A federated identity failed to exchange its token at the Security Token Service. Check the attribute condition of the pool provider and the caller (AWS role or GitHub ref)."
      filter      = "protoPayload.serviceName=\"sts.googleapis.com\" AND protoPayload.methodName=\"google.identity.sts.v1.SecurityTokenService.ExchangeToken\" AND protoPayload.status.code>0"
      scope       = "Workload Identity Federation exchanges in this project"
    }
    impersonation-denied = {
      display     = "Service account impersonation denied"
      description = "A federated principal tried to impersonate a trust federation service account and was refused. Confirm the workloadIdentityUser binding names the expected AWS role or GitHub ref."
      filter      = "protoPayload.serviceName=\"iamcredentials.googleapis.com\" AND protoPayload.methodName=\"GenerateAccessToken\" AND protoPayload.resourceName:\"serviceAccounts/${var.federation_sa_prefix}-\" AND protoPayload.status.code>0"
      scope       = "service accounts named ${var.federation_sa_prefix}-* in this project"
    }
  } : {}

  log_alerts = merge(local.platform_log_alerts, local.shared_log_alerts, local.federation_log_alerts)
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
      period = contains(
        ["sts-exchange-failed", "impersonation-denied"],
        each.key
      ) ? "300s" : "3600s"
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
    content   = "A Cloud NAT gateway in this project dropped outbound packets. Check port allocation and the number of connections of the gateway named in the alert."
    mime_type = "text/markdown"
  }

  conditions {
    display_name = "NAT dropped sent packets"

    condition_threshold {
      filter          = "resource.type=\"nat_gateway\" AND metric.type=\"router.googleapis.com/nat/dropped_sent_packets_count\""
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
