# GitHub Actions authenticates to AWS with OIDC: no static keys anywhere.
# Two roles, so that code from a pull request never gets write access:
# - plan:   read-only. Used by PR checks and by the plan job on main.
# - deploy: read-write on the dev stack only. Trusted only for jobs that run in
#           the GitHub environment var.github_environment, which requires a
#           manual approval and accepts deployments from main only.

locals {
  oidc_host = "token.actions.githubusercontent.com"

  # The repo uses GitHub's immutable OIDC subject
  # (gh api repos/<owner>/<name>/actions/oidc/customization/sub):
  # repo:<owner>@<owner_id>/<name>@<repo_id>:<context>. The numeric IDs mean a
  # renamed, deleted or re-created repo with the same name can't match.
  github_owner     = split("/", var.github_repository)[0]
  github_repo_name = split("/", var.github_repository)[1]
  sub_prefix       = "repo:${local.github_owner}@${var.github_owner_id}/${local.github_repo_name}@${var.github_repository_id}"

  # Name prefix of everything in the deployed stack (infra/envs/<env>).
  stack_prefix = "${var.project}-${var.github_environment}"

  account_id = data.aws_caller_identity.current.account_id

  state_key_arn = "${aws_s3_bucket.state.arn}/envs/${var.github_environment}/terraform.tfstate"

  lambda_function_arns = "arn:aws:lambda:${var.aws_region}:${local.account_id}:function:${local.stack_prefix}-*"
  iam_role_arns        = "arn:aws:iam::${local.account_id}:role/${local.stack_prefix}-*"
  state_machine_arns   = "arn:aws:states:${var.aws_region}:${local.account_id}:stateMachine:${local.stack_prefix}-*"
  log_group_arns = [
    "arn:aws:logs:${var.aws_region}:${local.account_id}:log-group:/aws/lambda/${local.stack_prefix}-*",
    "arn:aws:logs:${var.aws_region}:${local.account_id}:log-group:/aws/vendedlogs/states/${local.stack_prefix}-*",
  ]
}

resource "aws_iam_openid_connect_provider" "github" {
  url            = "https://${local.oidc_host}"
  client_id_list = ["sts.amazonaws.com"]
  # No thumbprint_list: AWS validates GitHub's certificate through its own
  # trusted CA library, and the aws provider no longer requires one.
}

# ---------------------------------------------------------------------------
# Shared statements
# ---------------------------------------------------------------------------

# Everything Terraform needs to refresh the dev stack. Explicit actions, scoped
# to the stack's own resources.
data "aws_iam_policy_document" "stack_read" {
  statement {
    sid = "ReadLambda"
    actions = [
      "lambda:GetFunction",
      "lambda:GetFunctionConfiguration",
      "lambda:GetFunctionCodeSigningConfig",
      "lambda:ListVersionsByFunction",
      "lambda:ListTags",
    ]
    resources = [local.lambda_function_arns]
  }

  statement {
    sid = "ReadRoles"
    actions = [
      "iam:GetRole",
      "iam:GetRolePolicy",
      "iam:ListRolePolicies",
      "iam:ListAttachedRolePolicies",
    ]
    resources = [local.iam_role_arns]
  }

  statement {
    sid = "ReadStateMachines"
    actions = [
      "states:DescribeStateMachine",
      "states:ListStateMachineVersions",
      "states:ListTagsForResource",
    ]
    resources = [local.state_machine_arns]
  }

  # The aws provider validates a definition in plan (once its inputs are
  # known) and before creating or updating a state machine. AWS authorizes
  # this against stateMachine:*, not a named state machine, so it can't use
  # the stack prefix. It only checks the ASL; it reads and changes nothing.
  statement {
    sid       = "ValidateStateMachineDefinitions"
    actions   = ["states:ValidateStateMachineDefinition"]
    resources = ["arn:aws:states:${var.aws_region}:${local.account_id}:stateMachine:*"]
  }

  statement {
    sid       = "ReadLogGroups"
    actions   = ["logs:ListTagsForResource"]
    resources = local.log_group_arns
  }

  # DescribeLogGroups is authorized against the account's log-group ARN
  # space, not one group, so it can't be narrowed to the stack's prefixes.
  # It returns metadata only (names, retention), never log events.
  statement {
    sid       = "DescribeLogGroups"
    actions   = ["logs:DescribeLogGroups"]
    resources = ["arn:aws:logs:${var.aws_region}:${local.account_id}:log-group:*"]
  }

  # No s3:prefix condition: init also lists workspaces under "env:/". The
  # bucket only holds state, so listing its keys reveals nothing else.
  statement {
    sid       = "ListStateBucket"
    actions   = ["s3:ListBucket"]
    resources = [aws_s3_bucket.state.arn]
  }

  statement {
    sid       = "ReadState"
    actions   = ["s3:GetObject"]
    resources = [local.state_key_arn]
  }
}

data "aws_iam_policy_document" "stack_write" {
  statement {
    sid = "WriteLambda"
    actions = [
      "lambda:CreateFunction",
      "lambda:DeleteFunction",
      "lambda:UpdateFunctionCode",
      "lambda:UpdateFunctionConfiguration",
      "lambda:TagResource",
      "lambda:UntagResource",
    ]
    resources = [local.lambda_function_arns]
  }

  # Creating a role and changing its inline policies is allowed only when the
  # role has the stack's permissions boundary (role-boundary.tf). That caps
  # every stack role, so these actions can't be used to escalate privileges.
  # Only inline policies: the modules never attach managed policies, so
  # iam:AttachRolePolicy is not granted. iam:DeleteRolePermissionsBoundary is
  # deliberately not granted either: a role can never lose its boundary.
  statement {
    sid = "WriteRolesWithBoundary"
    actions = [
      "iam:CreateRole",
      "iam:PutRolePolicy",
      "iam:DeleteRolePolicy",
      "iam:PutRolePermissionsBoundary",
    ]
    resources = [local.iam_role_arns]

    condition {
      test     = "StringEquals"
      variable = "iam:PermissionsBoundary"
      values   = [aws_iam_policy.stack_role_boundary.arn]
    }
  }

  # Safe without the condition: a role's boundary limits what it can do,
  # whoever its trust policy lets assume it.
  statement {
    sid = "WriteRoles"
    actions = [
      "iam:DeleteRole",
      "iam:UpdateRole",
      "iam:UpdateAssumeRolePolicy",
      "iam:TagRole",
      "iam:UntagRole",
      "iam:ListInstanceProfilesForRole",
    ]
    resources = [local.iam_role_arns]
  }

  statement {
    sid       = "PassRolesToStackServices"
    actions   = ["iam:PassRole"]
    resources = [local.iam_role_arns]

    condition {
      test     = "StringEquals"
      variable = "iam:PassedToService"
      values   = ["lambda.amazonaws.com", "states.amazonaws.com"]
    }
  }

  statement {
    sid = "WriteStateMachines"
    actions = [
      "states:CreateStateMachine",
      "states:UpdateStateMachine",
      "states:DeleteStateMachine",
      "states:TagResource",
      "states:UntagResource",
    ]
    resources = [local.state_machine_arns]
  }

  statement {
    sid = "WriteLogGroups"
    actions = [
      "logs:CreateLogGroup",
      "logs:DeleteLogGroup",
      "logs:PutRetentionPolicy",
      "logs:DeleteRetentionPolicy",
      "logs:TagResource",
      "logs:UntagResource",
    ]
    resources = local.log_group_arns
  }

  # Resource "*" is required: creating a state machine with logging makes the
  # caller set up log delivery, and these actions don't support resource-level
  # permissions. Same list AWS documents for Step Functions logging.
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
    ]
    resources = ["*"]
  }

  statement {
    sid     = "WriteStateAndLock"
    actions = ["s3:PutObject", "s3:DeleteObject"]
    resources = [
      local.state_key_arn,
      "${local.state_key_arn}.tflock",
    ]
  }

  # The S3 native lockfile is read back while locking.
  statement {
    sid       = "ReadLock"
    actions   = ["s3:GetObject"]
    resources = ["${local.state_key_arn}.tflock"]
  }
}

# ---------------------------------------------------------------------------
# Plan role (read-only)
# ---------------------------------------------------------------------------

data "aws_iam_policy_document" "plan_trust" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.oidc_host}:aud"
      values   = ["sts.amazonaws.com"]
    }

    # Pull requests in this repo (forks never get OIDC tokens) and the plan
    # job of the deploy workflow on main.
    condition {
      test     = "StringEquals"
      variable = "${local.oidc_host}:sub"
      values = [
        "${local.sub_prefix}:pull_request",
        "${local.sub_prefix}:ref:refs/heads/main",
      ]
    }
  }
}

resource "aws_iam_role" "github_plan" {
  name                 = "${var.project}-gha-plan"
  description          = "GitHub Actions: terraform plan (read-only) for ${var.github_repository}."
  assume_role_policy   = data.aws_iam_policy_document.plan_trust.json
  max_session_duration = 3600
}

resource "aws_iam_role_policy" "github_plan" {
  name   = "read-stack"
  role   = aws_iam_role.github_plan.id
  policy = data.aws_iam_policy_document.stack_read.json
}

# ---------------------------------------------------------------------------
# Deploy role (read-write, approval-gated environment only)
# ---------------------------------------------------------------------------

data "aws_iam_policy_document" "deploy_trust" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.oidc_host}:aud"
      values   = ["sts.amazonaws.com"]
    }

    # A job that uses an environment gets this sub (not the branch). The
    # environment's deployment branch policy limits it to main, and its
    # required reviewers are the manual approval.
    condition {
      test     = "StringEquals"
      variable = "${local.oidc_host}:sub"
      values   = ["${local.sub_prefix}:environment:${var.github_environment}"]
    }
  }
}

resource "aws_iam_role" "github_deploy" {
  name                 = "${var.project}-gha-deploy"
  description          = "GitHub Actions: terraform apply of envs/${var.github_environment} for ${var.github_repository}."
  assume_role_policy   = data.aws_iam_policy_document.deploy_trust.json
  max_session_duration = 3600
}

resource "aws_iam_role_policy" "github_deploy_read" {
  name   = "read-stack"
  role   = aws_iam_role.github_deploy.id
  policy = data.aws_iam_policy_document.stack_read.json
}

resource "aws_iam_role_policy" "github_deploy_write" {
  name   = "write-stack"
  role   = aws_iam_role.github_deploy.id
  policy = data.aws_iam_policy_document.stack_write.json
}
