# infra

Terraform for this repo. This folder is not a pnpm workspace package. It is an Nx project (`infra/project.json`), so `nx affected` notices changes here.

## Layout

- `bootstrap/` - S3 bucket for remote state. It uses local state and is applied **by hand, once**. See [bootstrap/README.md](bootstrap/README.md). The GitHub OIDC role is added here in phase 4.
- `modules/lambda/` - a Lambda function with an execution role that can only write to its own log group, a log group with 7-day retention, and JSON logging. It zips a built bundle with `archive_file`.
- `modules/step-function/` - a Standard state machine. Its role can only invoke the given Lambda ARNs, and its trust policy is limited to this account and state machine name. Execution history goes to a 7-day `/aws/vendedlogs/states/<name>` log group, without execution data (inputs and outputs).
- `envs/dev/` - the dev root module. It uses the S3 backend (native lockfile) and holds non-secret values in a committed `terraform.tfvars`.

Every resource gets the `project`, `env` and `managed_by=terraform` tags through the provider's `default_tags`.

## Commands (from the repo root)

```powershell
$env:AWS_PROFILE = 'personal'
pnpm nx run infra:fmt-check   # terraform fmt -check -recursive infra
pnpm nx run infra:validate    # init -backend=false + validate for each folder
pnpm nx run infra:plan        # builds greeter-lambda first, then plans envs/dev
```

`plan` needs the bucket from `bootstrap/` to exist. `archive_file` reads `apps/greeter-lambda/dist/`, so if you run `terraform plan` yourself, run `pnpm nx build @agentic-practice/greeter-lambda` first.

## Greeter state machine

The ASL definition lives in [apps/greeter-workflow](../apps/greeter-workflow/README.md), where it is tested. `envs/dev/main.tf` renders it with `templatefile()`, passing the Lambda ARN. The execution input is the greeter event. Once the stack is applied, start an execution like this:

```bash
arn=$(terraform -chdir=infra/envs/dev output -raw greeter_state_machine_arn)
aws stepfunctions start-execution --state-machine-arn "$arn" --input '{"name":"Ada","repeat":2}'
```

Invalid input (for example an unknown field) ends in the `InvalidInput` Fail state. Other errors end in `GreetingFailed`, after Lambda service errors have been retried.

Apply runs only in GitHub Actions (phase 4). The bootstrap stack is the one exception. Locally, run only `fmt`, `validate` and `plan`.
