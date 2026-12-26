terraform {
  required_version = ">= 1.10, < 2.0"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 6.0"
    }
  }
  backend "gcs" {}
}
variable "project" { type = string }
variable "region" { type = string }
variable "node_locations" { type = list(string) }
variable "admin_cidr" {
  type = string
  validation {
    condition     = can(cidrhost(var.admin_cidr, 0)) && var.admin_cidr != "0.0.0.0/0"
    error_message = "Supply a restricted operator CIDR."
  }
}
provider "google" {
  project = var.project
  region  = var.region
}
module "network" {
  source       = "../../../modules/gcp-network"
  project      = var.project
  name         = "gitops-prod"
  region       = var.region
  node_cidr    = "10.40.0.0/20"
  pod_cidr     = "10.41.0.0/16"
  service_cidr = "10.42.0.0/20"
}
module "gke" {
  source         = "../../../modules/gcp-gke"
  project        = var.project
  name           = "gitops-prod"
  location       = var.region
  node_locations = var.node_locations
  network        = module.network.network
  subnet         = module.network.subnet
  admin_cidr     = var.admin_cidr
  master_cidr    = "172.16.2.0/28"
  machine_type   = "e2-standard-2"
  desired        = 1
  protect        = true
}
module "registry" {
  source  = "../../../modules/gcp-registry"
  project = var.project
  region  = var.region
  name    = "gitops-prod"
}
output "cluster" { value = module.gke.name }
output "registry" { value = module.registry.registry }
