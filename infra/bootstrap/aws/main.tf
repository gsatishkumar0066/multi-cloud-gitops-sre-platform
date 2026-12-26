terraform {
  required_version = ">= 1.10, < 2.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
 }
variable "region" { type = string }
variable "bucket" { type = string }
variable "legacy_dynamodb" {
  type = bool
  default = false
}
variable "oidc_provider_arn" { type = string }
variable "environment_policy_arns" { type = map(string) }
provider "aws" { region = var.region }
module "state" {
  source          = "../../modules/aws-state"
  bucket          = var.bucket
  legacy_dynamodb = var.legacy_dynamodb
}
module "oidc" {
  source                  = "../../modules/aws-oidc"
  repository              = "gsatishkumar0066/multi-cloud-gitops-sre-platform"
  prefix                  = "gitops"
  oidc_provider_arn       = var.oidc_provider_arn
  environment_policy_arns = var.environment_policy_arns
}
output "bucket" { value = module.state.bucket }
output "roles" { value = module.oidc.roles }
