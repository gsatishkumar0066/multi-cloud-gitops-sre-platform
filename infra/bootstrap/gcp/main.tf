terraform {
  required_version = ">= 1.10, < 2.0"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 6.0"
    }
  }
 }
variable "project" { type = string }
variable "bucket" { type = string }
variable "region" { type = string }
variable "environment_roles" { type = map(set(string)) }
provider "google" {
  project = var.project
  region  = var.region
}
module "state" {
  source   = "../../modules/gcp-state"
  project  = var.project
  bucket   = var.bucket
  location = var.region
}
module "oidc" {
  source            = "../../modules/gcp-oidc"
  project           = var.project
  repository        = "gsatishkumar0066/multi-cloud-gitops-sre-platform"
  environment_roles = var.environment_roles
}
output "bucket" { value = module.state.bucket }
output "provider" { value = module.oidc.provider }
output "service_accounts" { value = module.oidc.service_accounts }
