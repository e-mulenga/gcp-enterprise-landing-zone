variable "project_id" {
  type        = string
  description = "Project that hosts the network."
}

variable "name" {
  type        = string
  description = "Resource name prefix, for example citric-123456789012-org-dev."
}

variable "region" {
  type        = string
  description = "Primary region."
}

variable "dr_region" {
  type        = string
  description = "Recovery region."
}

variable "public_cidr" {
  type        = string
  description = "Public subnet range in the primary region."
}

variable "private_cidr" {
  type        = string
  description = "Private subnet range in the primary region."
}

variable "dr_private_cidr" {
  type        = string
  description = "Private subnet range in the recovery region. Null skips the recovery subnet."
  default     = null
}

variable "enable_nat" {
  type        = bool
  description = "Create Cloud NAT for the private subnet. It is billed per hour and per GiB."
  default     = true
}

variable "public_web_ports" {
  type        = list(string)
  description = "Ports opened to the internet for instances tagged public-web. Empty opens none."
  default     = ["443"]
}

variable "iap_source_ranges" {
  type        = list(string)
  description = "Identity-Aware Proxy range used for SSH and RDP."
  default     = ["35.235.240.0/20"]
}

variable "flow_log_sampling" {
  type        = number
  description = "Share of flows logged (0 to 1). Lower values reduce log cost."
  default     = 0.1
}
