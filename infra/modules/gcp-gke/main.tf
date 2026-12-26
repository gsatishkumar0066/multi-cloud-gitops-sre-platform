variable "project" { type = string }
variable "name" { type = string }
variable "location" { type = string }
variable "network" { type = string }
variable "subnet" { type = string }
variable "admin_cidr" { type = string }
variable "desired" { type = number }
variable "machine_type" { type = string }
variable "node_locations" { type = list(string) }
variable "protect" { type = bool }
variable "master_cidr" { type = string }
resource "google_service_account" "node" {
  project      = var.project
  account_id   = "${var.name}-node"
  display_name = "GKE dedicated node identity"
}
resource "google_project_iam_member" "node" {
  for_each = toset(["roles/container.defaultNodeServiceAccount", "roles/artifactregistry.reader"])
  project  = var.project
  role     = each.value
  member   = "serviceAccount:${google_service_account.node.email}"
}
resource "google_container_cluster" "this" {
  project                  = var.project
  name                     = var.name
  location                 = var.location
  node_locations           = var.node_locations
  network                  = var.network
  subnetwork               = var.subnet
  remove_default_node_pool = true
  initial_node_count       = 1
  deletion_protection      = var.protect
  networking_mode          = "VPC_NATIVE"
  enable_intranode_visibility = true
  resource_labels = { project = "gitops-sre" }
  master_auth {
    client_certificate_config { issue_client_certificate = false }
  }
  network_policy {
    enabled  = true
    provider = "CALICO"
  }
  addons_config {
    network_policy_config { disabled = false }
  }
  release_channel { channel = "REGULAR" }
  ip_allocation_policy {
    cluster_secondary_range_name  = "pods"
    services_secondary_range_name = "services"
  }
  private_cluster_config {
    enable_private_nodes    = true
    enable_private_endpoint = false
    master_ipv4_cidr_block   = var.master_cidr
  }
  master_authorized_networks_config {
    cidr_blocks {
      cidr_block   = var.admin_cidr
      display_name = "operator"
    }
  }
  workload_identity_config { workload_pool = "${var.project}.svc.id.goog" }
}
resource "google_container_node_pool" "this" {
  project        = var.project
  name           = "private-workers"
  location       = var.location
  cluster        = google_container_cluster.this.name
  node_locations = var.node_locations
  node_count     = var.desired
  management {
    auto_repair  = true
    auto_upgrade = true
  }
  node_config {
    machine_type    = var.machine_type
    service_account = google_service_account.node.email
    oauth_scopes    = ["https://www.googleapis.com/auth/cloud-platform"]
    metadata        = { disable-legacy-endpoints = "true" }
    shielded_instance_config {
      enable_secure_boot          = true
      enable_integrity_monitoring = true
    }
    workload_metadata_config { mode = "GKE_METADATA" }
  }
  depends_on = [google_project_iam_member.node]
}
output "name" { value = google_container_cluster.this.name }
