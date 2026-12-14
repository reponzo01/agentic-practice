output "state_bucket_name" {
  description = "Name of the remote state bucket. Use it in envs/*/backend.tf."
  value       = aws_s3_bucket.state.bucket
}

output "github_plan_role_arn" {
  description = "Role for terraform plan in GitHub Actions. Used in .github/workflows."
  value       = aws_iam_role.github_plan.arn
}

output "stack_role_boundary_arn" {
  description = "Permissions boundary for the dev stack's IAM roles. Must match local.role_boundary_arn in infra/envs/dev/main.tf."
  value       = aws_iam_policy.stack_role_boundary.arn
}

output "github_deploy_role_arn" {
  description = "Role for terraform apply in GitHub Actions. Used in .github/workflows/deploy.yml."
  value       = aws_iam_role.github_deploy.arn
}
