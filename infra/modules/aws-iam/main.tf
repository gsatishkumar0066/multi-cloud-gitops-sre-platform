variable "name" { type = string }
data "aws_partition" "current" {}
locals {
  roles = {
    cluster = "eks.amazonaws.com"
    node    = "ec2.amazonaws.com"
  }
  policies = {
    cluster = "AmazonEKSClusterPolicy"
    node    = "AmazonEKSWorkerNodePolicy"
    cni     = "AmazonEKS_CNI_Policy"
    ecr     = "AmazonEC2ContainerRegistryReadOnly"
  }
}
resource "aws_iam_role" "this" {
  for_each = local.roles
  name     = "${var.name}-${each.key}"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{ Effect = "Allow", Principal = { Service = each.value }, Action = "sts:AssumeRole" }]
  })
}
resource "aws_iam_role_policy_attachment" "this" {
  for_each   = local.policies
  role       = aws_iam_role.this[each.key == "cluster" ? "cluster" : "node"].name
  policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy/${each.value}"
}
output "cluster_role" {
  value      = aws_iam_role.this["cluster"].arn
  depends_on = [aws_iam_role_policy_attachment.this]
}
output "node_role" {
  value      = aws_iam_role.this["node"].arn
  depends_on = [aws_iam_role_policy_attachment.this]
}
