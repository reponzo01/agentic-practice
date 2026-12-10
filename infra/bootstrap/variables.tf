variable "aws_region" {
  description = "AWS region for the state bucket."
  type        = string
}

variable "project" {
  description = "Project name, used in resource names and tags."
  type        = string
}

variable "noncurrent_version_retention_days" {
  description = "Days to keep old state file versions."
  type        = number
  default     = 90
}
