# ---------------------------------------------------------------- common (environments/common.tfvars)
variable "org_id" {
  type        = string
  description = "Numeric organization ID."
}

variable "billing_account" {
  type        = string
  description = "Billing account ID."
}

variable "prefix" {
  type        = string
  description = "Short organization prefix used in project IDs."
}

variable "project_suffix" {
  type        = string
  description = "Four character suffix that makes project IDs unique."
}

variable "primary_region" {
  type        = string
  description = "Primary region."
  default     = "africa-south1"
}

variable "dr_region" {
  type        = string
  description = "Recovery region."
  default     = "europe-west1"
}

variable "labels" {
  type        = map(string)
  description = "Common labels. Must include cost_center and owner."
}

# ---------------------------------------------------------------- organization
variable "state_bucket_override" {
  type        = string
  description = "Recovery only: read Landing Zone state from another bucket, such as the -dr replica."
  default     = null
}

variable "impersonate_service_account" {
  type        = string
  description = "Service account to impersonate for local runs. Leave null in pipelines."
  default     = null
}

variable "domain" {
  type        = string
  description = "Primary Cloud Identity or Google Workspace domain."
}

variable "protect_resources" {
  type        = bool
  description = "Folder deletion protection and project liens."
  default     = true
}

variable "allowed_locations" {
  type        = list(string)
  description = "Value groups for gcp.resourceLocations."
  default     = ["in:africa-south1-locations", "in:europe-west1-locations"]
}

variable "disabled_org_policies" {
  type        = set(string)
  description = "Constraints to leave unmanaged."
  default     = []
}

variable "existing_org_policies" {
  type        = set(string)
  description = "Constraints already set on the organization (Google enforces some on new organizations). They are imported."
  default     = []
}

variable "allowed_policy_member_customer_ids" {
  type        = list(string)
  description = "Partner Cloud Identity customer IDs allowed in IAM policies."
  default     = []
}

variable "policy_overrides" {
  type = map(object({
    parent         = string
    constraint     = string
    enforce        = optional(bool)
    allow_all      = optional(bool)
    allowed_values = optional(list(string))
    denied_values  = optional(list(string))
  }))
  description = "Narrow organization policy exceptions."
  default     = {}
}

variable "essential_contacts" {
  type        = map(list(string))
  description = "Email => notification categories."
  default     = {}
}

# ---------------------------------------------------------------- identity
variable "groups" {
  type        = map(string)
  description = "Group email for each role key."

  validation {
    condition = alltrue([
      for k in ["org_admins", "billing_admins", "security_admins", "network_admins", "platform_admins", "auditors", "developers", "break_glass"] :
      contains(keys(var.groups), k)
    ])
    error_message = "groups must define org_admins, billing_admins, security_admins, network_admins, platform_admins, auditors, developers and break_glass."
  }
}

variable "create_groups" {
  type        = bool
  description = "Create the groups in Cloud Identity."
  default     = false
}

variable "organization_roles" {
  type        = map(list(string))
  description = "Standing organization roles per group. Elevated roles come from jit_entitlements."
  default = {
    org_admins = [
      "roles/iam.organizationRoleViewer",
      "roles/resourcemanager.folderViewer",
      "roles/resourcemanager.organizationViewer",
    ]
    billing_admins  = ["roles/resourcemanager.organizationViewer"]
    security_admins = ["roles/iam.securityReviewer", "roles/logging.viewer", "roles/orgpolicy.policyViewer", "roles/securitycenter.adminViewer"]
    network_admins  = ["roles/compute.networkViewer", "roles/resourcemanager.folderViewer"]
    platform_admins = ["roles/browser", "roles/serviceusage.serviceUsageViewer"]
    auditors        = ["roles/cloudasset.viewer", "roles/iam.securityReviewer", "roles/logging.viewer", "roles/orgpolicy.policyViewer"]
  }
}

variable "folder_roles" {
  type = map(object({
    group  = string
    folder = string
    roles  = list(string)
  }))
  description = "Folder IAM. folder is a folder key: prod, nonprod, dev, test, shared, security, networking, sandbox."
  default = {
    network-admins     = { group = "network_admins", folder = "networking", roles = ["roles/compute.networkAdmin", "roles/compute.securityAdmin", "roles/dns.admin"] }
    security-admins    = { group = "security_admins", folder = "security", roles = ["roles/viewer", "roles/cloudkms.viewer"] }
    platform-shared    = { group = "platform_admins", folder = "shared", roles = ["roles/viewer"] }
    developers-dev     = { group = "developers", folder = "dev", roles = ["roles/viewer"] }
    developers-sandbox = { group = "developers", folder = "sandbox", roles = ["roles/resourcemanager.projectCreator"] }
  }
}

variable "project_creator_members" {
  type        = list(string)
  description = "Members, besides the org pipeline, that keep organization-wide Project Creator."
  default     = []
}

variable "break_glass_users" {
  type        = list(string)
  description = "At least two cloud-only emergency accounts."
  default     = []
}

variable "jit_entitlements" {
  type = map(object({
    scope            = string
    roles            = list(string)
    eligible_groups  = list(string)
    approver_groups  = list(string)
    max_duration     = optional(string, "3600s")
    notify_addresses = optional(list(string), [])
  }))
  description = "Just-in-time access. scope is \"organization\" or a folder key."
  default     = {}
}

variable "ci_identities" {
  type = map(object({
    repository         = string
    github_environment = optional(string)
    organization_roles = optional(list(string), [])
  }))
  description = "Pipeline identities for downstream repositories."
  default     = {}
}

# ---------------------------------------------------------------- network
variable "dns_domain" {
  type        = string
  description = "Private parent domain, with a trailing dot."
  default     = "gcp.corp.internal."

  validation {
    condition     = endswith(var.dns_domain, ".")
    error_message = "dns_domain must end with a dot."
  }
}

variable "hub_network" {
  type = object({
    address_space = string
    subnets = map(object({
      region    = string
      cidr      = string
      secondary = optional(map(string), {})
      flow_logs = optional(bool, true)
    }))
    nat_regions            = optional(set(string), ["primary"])
    inbound_dns_forwarding = optional(bool, false)
    onprem_dns = optional(map(object({
      domain  = string
      servers = list(string)
    })), {})
    vpn = optional(object({
      region    = string
      peer_asn  = number
      peer_ips  = list(string)
      bgp_peers = list(object({ cloud_router_ip = string, peer_ip = string }))
      # Peered spoke ranges are not advertised by default. List them here.
      advertised_ranges = optional(list(string), [])
    }))
  })
  description = "Management and hub network."
}

variable "vpn_shared_secret" {
  type        = string
  description = "HA VPN shared secret. Supply as TF_VAR_vpn_shared_secret."
  default     = null
  sensitive   = true
}

# ---------------------------------------------------------------- security
variable "prod_cmek_services" {
  type        = set(string)
  description = "Services in which Production resources cannot be created without a customer-managed key."
  default = [
    "artifactregistry.googleapis.com",
    "bigquery.googleapis.com",
    "compute.googleapis.com",
    "container.googleapis.com",
    "pubsub.googleapis.com",
    "secretmanager.googleapis.com",
    "storage.googleapis.com",
  ]
}

variable "kms_protection_level" {
  type        = string
  description = "SOFTWARE or HSM."
  default     = "SOFTWARE"
}

variable "shared_secrets" {
  type        = set(string)
  description = "Secret containers in the security operations project."
  default     = []
}

variable "enable_scc_notifications" {
  type        = bool
  description = "Stream SCC findings to Pub/Sub. Activate the SCC Standard tier first."
  default     = true
}

variable "scc_premium_enabled" {
  type        = bool
  description = "Opt in to Premium features (security posture). Activate Premium or Enterprise first."
  default     = false
}

variable "dlp_info_types" {
  type        = list(string)
  description = "Detectors in the shared inspect template."
  default = [
    "AUTH_TOKEN",
    "CREDIT_CARD_NUMBER",
    "EMAIL_ADDRESS",
    "ENCRYPTION_KEY",
    "GCP_API_KEY",
    "GCP_CREDENTIALS",
    "IBAN_CODE",
    "PASSPORT",
    "PASSWORD",
    "PHONE_NUMBER",
    "SOUTH_AFRICA_ID_NUMBER",
  ]
}

variable "existing_access_policy_id" {
  type        = string
  description = "Numeric ID of an existing organization access policy, if there is one."
  default     = null
}

variable "trusted_access" {
  type = object({
    members    = optional(list(string), [])
    ip_ranges  = optional(list(string), [])
    region_ids = optional(list(string), [])
  })
  description = "Access level for entry into service perimeters."
  default     = {}
}

# ---------------------------------------------------------------- logging and monitoring
variable "log_retention_days" {
  type        = number
  description = "Central log bucket retention."
  default     = 365
}

variable "archive_retention_days" {
  type        = number
  description = "Audit archive retention."
  default     = 2555
}

variable "lock_archive_retention" {
  type        = bool
  description = "Irreversible lock on the archive retention policy."
  default     = false
}

variable "log_bucket_cmek_enabled" {
  type        = bool
  description = "Encrypt the central log bucket with CMEK. Cannot be reversed."
  default     = true
}

variable "enable_log_analytics" {
  type        = bool
  description = "Log Analytics on the central bucket."
  default     = true
}

variable "enable_linked_dataset" {
  type        = bool
  description = "BigQuery linked dataset over the central bucket."
  default     = false
}

variable "enable_siem_topic" {
  type        = bool
  description = "Stream audit logs to Pub/Sub."
  default     = false
}

variable "alert_emails" {
  type        = map(string)
  description = "Notification channel name => email."
}

# ---------------------------------------------------------------- platform and finops
variable "artifact_writers" {
  type        = set(string)
  description = "CI identity keys allowed to push artifacts."
  default     = []
}

variable "artifact_readers" {
  type        = set(string)
  description = "CI identity keys allowed to pull artifacts."
  default     = []
}

variable "enable_vulnerability_scanning" {
  type        = bool
  description = "Scan container images in Artifact Registry. Billed per image."
  default     = true
}

variable "budgets" {
  type = map(object({
    amount           = number
    folders          = optional(list(string), [])
    thresholds       = optional(list(number), [0.5, 0.8, 1.0])
    forecast_percent = optional(number, 1.0)
  }))
  description = "Monthly budgets. folders holds folder keys; empty means the whole billing account."
}

variable "billing_export_location" {
  type        = string
  description = "BigQuery location for billing export."
  default     = "europe-west1"
}

variable "billing_export_viewers" {
  type        = set(string)
  description = "Group keys that may read billing data."
  default     = ["billing_admins"]
}
