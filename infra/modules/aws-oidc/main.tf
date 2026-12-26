variable "repository" { type = string }
variable "oidc_provider_arn" { type = string }
variable "prefix" { type = string }
variable "environment_policy_arns" { type = map(string) }
resource "aws_iam_role" "github" {
  for_each = var.environment_policy_arns
  name     = "${var.prefix}-${each.key}"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = { Federated = var.oidc_provider_arn }
      Action = "sts:AssumeRoleWithWebIdentity"
      Condition = {
        StringEquals = {
          "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
          "token.actions.githubusercontent.com:sub" = "repo:${var.repository}:environment:${each.key}"
        }
      }
    }]
  })
}
resource "aws_iam_role_policy_attachment" "github" {
  for_each   = var.environment_policy_arns
  role       = aws_iam_role.github[each.key].name
  policy_arn = each.value
}
output "roles" { value = { for k, v in aws_iam_role.github : k => v.arn } }
