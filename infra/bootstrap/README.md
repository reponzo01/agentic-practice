# bootstrap

Creates the S3 bucket that holds remote Terraform state for `infra/envs/*`. It has versioning, SSE-S3 encryption, blocked public access, a TLS-only policy, and `prevent_destroy`. State locking uses the S3 native lockfile, so there is no DynamoDB table.

It also creates the GitHub Actions OIDC identity provider and two CI roles (`github-oidc.tf`). CI can't create the role it signs in with, so these live here:

| Role                          | Trusted for (`sub` claim)                                     | Can do                                                                                                                    |
| ----------------------------- | ------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------- |
| `agentic-practice-gha-plan`   | `repo:<repo>:pull_request`, `repo:<repo>:ref:refs/heads/main` | Read the dev stack and its state. Plans run with `-lock=false`, so it never writes.                                       |
| `agentic-practice-gha-deploy` | `repo:<repo>:environment:dev` only                            | Plus create, update and delete the dev stack's resources (names `agentic-practice-dev-*`), write the state and lock file. |

`<repo>` is GitHub's immutable subject form, `<owner>@<owner_id>/<name>@<repo_id>`, which this repo uses (check with `gh api repos/<owner>/<name>/actions/oidc/customization/sub`). The IDs are in `terraform.tfvars`. If the role can't be assumed (`Not authorized to perform sts:AssumeRoleWithWebIdentity`), compare that prefix with the trust policy first.

The deploy role can create a stack role, or change its inline policies, only if the role has the permissions boundary `agentic-practice-dev-role-boundary` (`role-boundary.tf`). The boundary caps every stack role at Lambda logging, invoking the stack's functions and Step Functions log delivery, so Terraform merged to `main` can't create an admin role. It can't remove a boundary or edit the boundary policy either. When a stack role needs a new permission, add it to the boundary too, and apply this stack before merging.

A job that uses a GitHub environment gets the environment as its `sub`, not the branch. The `dev` environment's settings (required reviewer, deployments from `main` only) are what tie the deploy role to an approved run on `main`. Neither role can change itself: their names don't match `agentic-practice-dev-*`.

This stack uses **local state**, because it creates the bucket that remote state lives in. It is applied **by hand**: once at the start, and again when the CI roles change. It is the only exception to the rule that apply runs only in GitHub Actions.

```powershell
$env:AWS_PROFILE = 'personal'
terraform -chdir=infra/bootstrap init
terraform -chdir=infra/bootstrap plan
terraform -chdir=infra/bootstrap apply   # by hand
```

After apply, check that:

- the `state_bucket_name` output matches `bucket` in `infra/envs/dev/backend.tf`.
- the `github_plan_role_arn` and `github_deploy_role_arn` outputs match the role ARNs in `.github/workflows/`.
- the `stack_role_boundary_arn` output matches `local.role_boundary_arn` in `infra/envs/dev/main.tf`.

`terraform.tfstate` in this folder is gitignored. Keep it somewhere safe. If you lose it, run `terraform import` for each resource to recover (for example `terraform import aws_s3_bucket.state <bucket>`).

When the dev stack gains a new resource type, add its actions to `stack_read` / `stack_write` in `github-oidc.tf` and apply this stack before merging.
