terraform {
  required_version = ">= 1.11.0, < 2.0.0"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 8.12"
    }
    google-beta = {
      source  = "hashicorp/google-beta"
      version = "~> 8.12"
    }
    time = {
      source  = "hashicorp/time"
      version = "~> 0.13"
    }
  }
}

provider "google" {
  region                      = var.primary_region
  billing_project             = local.seed_project_id
  user_project_override       = true
  impersonate_service_account = var.impersonate_service_account
}

provider "google-beta" {
  region                      = var.primary_region
  billing_project             = local.seed_project_id
  user_project_override       = true
  impersonate_service_account = var.impersonate_service_account
}
