variable "project" { type = string }
variable "region" { type = string }
variable "name" { type = string }
resource "google_artifact_registry_repository" "this" {
  project       = var.project
  location      = var.region
  repository_id = var.name
  format        = "DOCKER"
  docker_config { immutable_tags = true }
}
output "registry" { value = "${var.region}-docker.pkg.dev/${var.project}/${google_artifact_registry_repository.this.repository_id}" }
