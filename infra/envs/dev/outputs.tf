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

output "greeter_state_machine_arn" {
  description = "Greeter state machine ARN (for aws stepfunctions start-execution)."
  value       = module.greeter_state_machine.state_machine_arn
}

output "greeter_state_machine_name" {
  description = "Greeter state machine name."
  value       = module.greeter_state_machine.state_machine_name
}

output "greeter_state_machine_log_group_name" {
  description = "Greeter state machine execution-history log group."
  value       = module.greeter_state_machine.log_group_name
}
