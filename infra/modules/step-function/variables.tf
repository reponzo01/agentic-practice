variable "name" {
  description = "State machine name. Also names the role and the log group."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9_-]{1,80}$", var.name))
    error_message = "name must be 1-80 letters, digits, hyphens or underscores."
  }
}

variable "definition" {
  description = "Rendered ASL definition (JSON), for example from templatefile()."
  type        = string

  validation {
    condition     = can(jsondecode(var.definition))
    error_message = "definition must be valid JSON."
  }
}

variable "lambda_function_arns" {
  description = "Unqualified ARNs of the Lambda functions the state machine may invoke (their versions and aliases are included)."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for arn in var.lambda_function_arns : can(regex("^arn:[^:]+:lambda:[^:]+:[0-9]{12}:function:[A-Za-z0-9_-]+$", arn))])
    error_message = "lambda_function_arns must be unqualified Lambda function ARNs."
  }
}

variable "permissions_boundary" {
  description = "ARN of the IAM permissions boundary for the state machine's role. Required: the deploy role can only create roles that have the stack's boundary."
  type        = string

  validation {
    condition     = can(regex("^arn:[^:]+:iam::[0-9]{12}:policy/.+$", var.permissions_boundary))
    error_message = "permissions_boundary must be an IAM policy ARN."
  }
}

variable "log_level" {
  description = "Execution history log level. Execution data (inputs/outputs) is never logged."
  type        = string
  default     = "ALL"

  validation {
    condition     = contains(["ALL", "ERROR", "FATAL", "OFF"], var.log_level)
    error_message = "log_level must be ALL, ERROR, FATAL or OFF."
  }
}

variable "log_retention_days" {
  description = "CloudWatch log retention in days."
  type        = number
  default     = 7

  validation {
    condition     = contains([1, 3, 5, 7, 14, 30, 60, 90], var.log_retention_days)
    error_message = "log_retention_days must be one of 1, 3, 5, 7, 14, 30, 60, 90."
  }
}

variable "tags" {
  description = "Extra tags, added to the provider's default_tags."
  type        = map(string)
  default     = {}
}
