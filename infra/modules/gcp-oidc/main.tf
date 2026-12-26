variable "project" { type = string }
variable "repository" { type = string }
variable "environment_roles" { type = map(set(string)) }
resource "google_iam_workload_identity_pool" "github" {
  project                   = var.project
  workload_identity_pool_id = "github-gitops"
}
resource "google_iam_workload_identity_pool_provider" "github" {
  project                            = var.project
  workload_identity_pool_id          = google_iam_workload_identity_pool.github.workload_identity_pool_id
  workload_identity_pool_provider_id = "github"
  attribute_mapping = {
    "google.subject" = "assertion.sub"
    "attribute.env"  = "assertion.sub.extract('environment:{env}')"
  }
  attribute_condition = "assertion.repository == '${var.repository}' && assertion.sub.startsWith('repo:${var.repository}:environment:')"
  oidc { issuer_uri = "https://token.actions.githubusercontent.com" }
}
resource "google_service_account" "github" {
  for_each   = var.environment_roles
  project    = var.project
  account_id = "gitops-${each.key}"
}
resource "google_service_account_iam_member" "github" {
  for_each           = var.environment_roles
  service_account_id = google_service_account.github[each.key].name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.github.name}/attribute.env/${each.key}"
}
locals {
  grants = merge([for env, roles in var.environment_roles : {
    for role in roles : "${env}:${role}" => { env = env, role = role }
  }]...)
}
resource "google_project_iam_member" "github" {
  for_each = local.grants
  project  = var.project
  role     = each.value.role
  member   = "serviceAccount:${google_service_account.github[each.value.env].email}"
}
output "provider" { value = google_iam_workload_identity_pool_provider.github.name }
output "service_accounts" { value = { for k, v in google_service_account.github : k => v.email } }
