variable "aws_region" {
  description = "AWS region for the state bucket."
  type        = string
}

variable "project" {
  description = "Project name, used in resource names and tags."
  type        = string
}

variable "github_repository" {
  description = "GitHub repository (owner/name) whose workflows may assume the CI roles."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$", var.github_repository))
    error_message = "Use the form owner/name."
  }
}

variable "github_owner_id" {
  description = "Numeric ID of the repository owner (gh api repos/<owner>/<name> --jq .owner.id). Part of the immutable OIDC subject."
  type        = number
}

variable "github_repository_id" {
  description = "Numeric ID of the repository (gh api repos/<owner>/<name> --jq .id). Part of the immutable OIDC subject."
  type        = number
}

variable "github_environment" {
  description = "GitHub environment (with required reviewers) allowed to deploy. Also the env name of the deployed stack (infra/envs/<env>)."
  type        = string
  default     = "dev"
}

variable "noncurrent_version_retention_days" {
  description = "Days to keep old state file versions."
  type        = number
  default     = 90
}
