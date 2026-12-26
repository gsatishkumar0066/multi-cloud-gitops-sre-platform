variable "name" { type = string }
variable "subnets" { type = list(string) }
variable "cluster_role" { type = string }
variable "node_role" { type = string }
variable "admin_cidrs" { type = list(string) }
variable "admin_role_arn" { type = string }
variable "desired" { type = number }
variable "instance_type" { type = string }
variable "kubernetes_version" { type = string }
resource "aws_eks_cluster" "this" {
  name     = var.name
  role_arn = var.cluster_role
  version  = var.kubernetes_version
  enabled_cluster_log_types = ["api", "audit", "authenticator", "controllerManager", "scheduler"]
  access_config {
    authentication_mode                         = "API"
    bootstrap_cluster_creator_admin_permissions = false
  }
  vpc_config {
    subnet_ids              = var.subnets
    endpoint_private_access = true
    endpoint_public_access  = true
    public_access_cidrs     = var.admin_cidrs
  }
}
resource "aws_eks_access_entry" "admin" {
  cluster_name  = aws_eks_cluster.this.name
  principal_arn = var.admin_role_arn
  type          = "STANDARD"
}
resource "aws_eks_access_policy_association" "admin" {
  cluster_name  = aws_eks_cluster.this.name
  principal_arn = aws_eks_access_entry.admin.principal_arn
  policy_arn    = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"
  access_scope { type = "cluster" }
}
resource "aws_eks_node_group" "this" {
  cluster_name    = aws_eks_cluster.this.name
  node_group_name = "private-workers"
  node_role_arn   = var.node_role
  subnet_ids      = var.subnets
  instance_types  = [var.instance_type]
  scaling_config {
    desired_size = var.desired
    min_size     = var.desired
    max_size     = var.desired + 2
  }
}
resource "aws_ecr_repository" "app" {
  name                 = var.name
  image_tag_mutability = "IMMUTABLE"
  image_scanning_configuration { scan_on_push = true }
}
output "name" { value = aws_eks_cluster.this.name }
output "registry" { value = aws_ecr_repository.app.repository_url }
