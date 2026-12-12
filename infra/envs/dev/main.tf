module "greeter_lambda" {
  source = "../../modules/lambda"

  function_name = "${var.project}-${var.env}-greeter"
  # Build first: pnpm nx build @agentic-practice/greeter-lambda
  source_dir  = "${path.root}/../../../apps/greeter-lambda/dist"
  handler     = "handler.handler"
  environment = var.greeter_environment
}

module "greeter_state_machine" {
  source = "../../modules/step-function"

  name = "${var.project}-${var.env}-greeter"
  # Tested in apps/greeter-workflow (pnpm nx test @agentic-practice/greeter-workflow).
  definition = templatefile("${path.root}/../../../apps/greeter-workflow/src/greeter.asl.json", {
    greeter_function_arn = module.greeter_lambda.function_arn
  })
  lambda_function_arns = [module.greeter_lambda.function_arn]
}
