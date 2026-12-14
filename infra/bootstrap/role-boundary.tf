# Permissions boundary for every IAM role in the dev stack.
#
# The deploy role creates the stack's roles and writes their inline policies.
# Without a boundary, Terraform merged to main could give a new
# agentic-practice-dev-* role any policy and any trust policy, which is a path
# to account admin. The deploy role may only create or change a role that has
# this boundary (see WriteRolesWithBoundary in github-oidc.tf), so a stack role
# can never do more than what is listed here, whatever its own policies say.
#
# Keep it the union of what the stack's roles need. The name is mirrored in
# infra/envs/<env>/main.tf (local.role_boundary_arn).

data "aws_iam_policy_document" "stack_role_boundary" {
  # Lambda functions write to their own log groups.
  statement {
    sid = "WriteLambdaLogs"
    actions = [
      "logs:CreateLogStream",
      "logs:PutLogEvents",
    ]
    resources = ["arn:aws:logs:${var.aws_region}:${local.account_id}:log-group:/aws/lambda/${local.stack_prefix}-*"]
  }

  # State machines invoke the stack's functions (and their versions/aliases).
  statement {
    sid       = "InvokeStackLambdas"
    actions   = ["lambda:InvokeFunction"]
    resources = [local.lambda_function_arns]
  }

  # Resource "*" is required: Step Functions logging uses these log-delivery
  # actions, which don't support resource-level permissions. Same list as the
  # state machine role in infra/modules/step-function.
  statement {
    sid = "StateMachineLogDelivery"
    actions = [
      "logs:CreateLogDelivery",
      "logs:GetLogDelivery",
      "logs:UpdateLogDelivery",
      "logs:DeleteLogDelivery",
      "logs:ListLogDeliveries",
      "logs:PutResourcePolicy",
      "logs:DescribeResourcePolicies",
      "logs:DescribeLogGroups",
    ]
    resources = ["*"]
  }
}

# Its ARN is under policy/, not role/, so the deploy role (scoped to
# role/agentic-practice-dev-*) can't change or delete it.
resource "aws_iam_policy" "stack_role_boundary" {
  name        = "${local.stack_prefix}-role-boundary"
  description = "Permissions boundary for the ${local.stack_prefix} stack's IAM roles."
  policy      = data.aws_iam_policy_document.stack_role_boundary.json
}
