module "greeter_lambda" {
  source = "../../modules/lambda"

  function_name = "${var.project}-${var.env}-greeter"
  # Build first: pnpm nx build @agentic-practice/greeter-lambda
  source_dir  = "${path.root}/../../../apps/greeter-lambda/dist"
  handler     = "handler.handler"
  environment = var.greeter_environment
}
