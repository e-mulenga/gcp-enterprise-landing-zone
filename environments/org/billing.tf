module "billing" {
  source = "../../modules/billing"

  billing_account          = var.billing_account
  project_id               = module.projects["billing"].project_id
  export_location          = var.billing_export_location
  export_viewers           = toset([for g in var.billing_export_viewers : module.iam.group_members[g]])
  notification_channel_ids = slice(values(module.monitoring.platform_notification_channel_ids), 0, min(5, length(var.alert_emails)))
  labels                   = merge(var.labels, { environment = "shared" })

  budgets = {
    for name, b in var.budgets : name => {
      amount           = b.amount
      ancestors        = length(b.folders) == 0 ? null : [for f in b.folders : module.folders.ids[f]]
      thresholds       = b.thresholds
      forecast_percent = b.forecast_percent
    }
  }

  depends_on = [module.organization]
}
