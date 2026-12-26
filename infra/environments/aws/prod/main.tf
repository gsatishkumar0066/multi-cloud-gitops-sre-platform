terraform {
  required_version = ">= 1.10, < 2.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
  backend "s3" {}
}
variable "region" { type = string }
variable "azs" { type = list(string) }
variable "admin_cidrs" {
  type = list(string)
  validation {
    condition     = length(var.admin_cidrs) > 0 && alltrue([for c in var.admin_cidrs : can(cidrhost(c, 0)) && c != "0.0.0.0/0" && c != "::/0"])
    error_message = "Supply an explicit restricted operator 10.20.0.0/16."
  }
}
variable "admin_role_arn" { type = string }
variable "kubernetes_version" { type = string }
provider "aws" {
  region = var.region
  default_tags { tags = { Project = "gitops-sre", Environment = "prod" } }
}
module "network" {
  source     = "../../../modules/aws-network"
  name       = "gitops-prod"
  cidr       = "10.20.0.0/16"
  azs        = var.azs
  single_nat = false
}
module "iam" {
  source = "../../../modules/aws-iam"
  name   = "gitops-prod"
}
module "eks" {
  source             = "../../../modules/aws-eks"
  name               = "gitops-prod"
  subnets            = module.network.private_subnets
  cluster_role       = module.iam.cluster_role
  node_role          = module.iam.node_role
  admin_cidrs        = var.admin_cidrs
  admin_role_arn     = var.admin_role_arn
  desired            = 3
  instance_type      = "t3.medium"
  kubernetes_version = var.kubernetes_version
}
output "cluster" { value = module.eks.name }
output "registry" { value = module.eks.registry }
