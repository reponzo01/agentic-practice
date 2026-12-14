data "aws_caller_identity" "current" {}
data "aws_region" "current" {}
data "aws_partition" "current" {}

locals {
  # Built from parts, not from aws_sfn_state_machine.this.arn, because the
  # role's trust policy needs it before the state machine exists.
  state_machine_arn = "arn:${data.aws_partition.current.partition}:states:${data.aws_region.current.region}:${data.aws_caller_identity.current.account_id}:stateMachine:${var.name}"
}

# The /aws/vendedlogs/ prefix is what AWS recommends for Step Functions log
# groups: it avoids the CloudWatch Logs resource policy size limit.
resource "aws_cloudwatch_log_group" "this" {
  name              = "/aws/vendedlogs/states/${var.name}"
  retention_in_days = var.log_retention_days
  tags              = var.tags
}

# Confused-deputy protection: only this account's state machine of this name
# can assume the role.
data "aws_iam_policy_document" "assume_role" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["states.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [data.aws_caller_identity.current.account_id]
    }

    condition {
      test     = "ArnLike"
      variable = "aws:SourceArn"
      values   = [local.state_machine_arn]
    }
  }
}

resource "aws_iam_role" "this" {
  name                 = "${var.name}-sfn-role"
  assume_role_policy   = data.aws_iam_policy_document.assume_role.json
  permissions_boundary = var.permissions_boundary
  tags                 = var.tags
}

data "aws_iam_policy_document" "invoke_lambda" {
  count = length(var.lambda_function_arns) > 0 ? 1 : 0

  statement {
    actions = ["lambda:InvokeFunction"]
    # The function itself plus its versions and aliases (<arn>:<qualifier>).
    resources = flatten([for arn in var.lambda_function_arns : [arn, "${arn}:*"]])
  }
}

resource "aws_iam_role_policy" "invoke_lambda" {
  count = length(var.lambda_function_arns) > 0 ? 1 : 0

  name   = "invoke-lambda"
  role   = aws_iam_role.this.id
  policy = data.aws_iam_policy_document.invoke_lambda[0].json
}

# Resource "*" is required here: these CloudWatch Logs log-delivery actions
# don't support resource-level permissions. This is the policy AWS documents
# for Step Functions logging. The actions only manage log delivery; they
# can't read or write log events.
data "aws_iam_policy_document" "log_delivery" {
  statement {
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

resource "aws_iam_role_policy" "log_delivery" {
  name   = "log-delivery"
  role   = aws_iam_role.this.id
  policy = data.aws_iam_policy_document.log_delivery.json
}

resource "aws_sfn_state_machine" "this" {
  name       = var.name
  type       = "STANDARD"
  role_arn   = aws_iam_role.this.arn
  definition = var.definition

  logging_configuration {
    log_destination = "${aws_cloudwatch_log_group.this.arn}:*"
    level           = var.log_level
    # Never log execution inputs and outputs (they hold user data).
    include_execution_data = false
  }

  tags = var.tags

  depends_on = [
    aws_iam_role_policy.invoke_lambda,
    aws_iam_role_policy.log_delivery,
  ]
}
