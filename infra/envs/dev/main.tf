data "aws_caller_identity" "current" {}

locals {
  # Created by infra/bootstrap (output stack_role_boundary_arn, role-boundary.tf).
  # Built from its name instead of looked up, so the read-only plan role needs
  # no extra permissions. The deploy role can only create roles with it.
  role_boundary_arn = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:policy/${var.project}-${var.env}-role-boundary"
}

module "greeter_lambda" {
  source = "../../modules/lambda"

  function_name = "${var.project}-${var.env}-greeter"
  # Build first: pnpm nx build @agentic-practice/greeter-lambda
  source_dir           = "${path.root}/../../../apps/greeter-lambda/dist"
  handler              = "handler.handler"
  environment          = var.greeter_environment
  permissions_boundary = local.role_boundary_arn
}

module "greeter_state_machine" {
  source = "../../modules/step-function"

  name = "${var.project}-${var.env}-greeter"
  # Tested in apps/greeter-workflow (pnpm nx test @agentic-practice/greeter-workflow).
  definition = templatefile("${path.root}/../../../apps/greeter-workflow/src/greeter.asl.json", {
    greeter_function_arn = module.greeter_lambda.function_arn
  })
  lambda_function_arns = [module.greeter_lambda.function_arn]
  permissions_boundary = local.role_boundary_arn
}
