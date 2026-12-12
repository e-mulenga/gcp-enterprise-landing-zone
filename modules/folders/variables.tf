variable "parent" {
  type        = string
  description = "Parent of the folders, for example organizations/123456789012."
}

variable "folders" {
  type        = map(string)
  description = "Folders to create, keyed by short name, with the display name as value."
}

variable "deletion_protection" {
  type        = bool
  description = "Block deletion of the folders. Keep true outside throwaway tests."
  default     = true
}
