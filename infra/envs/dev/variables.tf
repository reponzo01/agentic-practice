variable "aws_region" {
  description = "AWS region."
  type        = string
}

variable "project" {
  description = "Project name, used in resource names and tags."
  type        = string
}

variable "env" {
  description = "Environment name, used in resource names and tags."
  type        = string
}

variable "greeter_environment" {
  description = "Optional GREETER_* overrides (DEFAULT_NAME, GREETING, REPEAT, UPPERCASE). Not for secrets."
  type        = map(string)
  default     = {}

  validation {
    condition = alltrue([
      for k in keys(var.greeter_environment) :
      contains(["GREETER_DEFAULT_NAME", "GREETER_GREETING", "GREETER_REPEAT", "GREETER_UPPERCASE"], k)
    ])
    error_message = "greeter_environment keys must be GREETER_DEFAULT_NAME, GREETER_GREETING, GREETER_REPEAT or GREETER_UPPERCASE."
  }
}
