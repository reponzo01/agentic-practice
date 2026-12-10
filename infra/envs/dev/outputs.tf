output "greeter_function_name" {
  description = "Greeter Lambda function name."
  value       = module.greeter_lambda.function_name
}

output "greeter_function_arn" {
  description = "Greeter Lambda function ARN."
  value       = module.greeter_lambda.function_arn
}

output "greeter_log_group_name" {
  description = "Greeter Lambda log group."
  value       = module.greeter_lambda.log_group_name
}
