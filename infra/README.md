# infra

Terraform for this repo. This folder is not a pnpm workspace package. It is an Nx project (`infra/project.json`), so `nx affected` notices changes here.

## Layout

- `bootstrap/` - S3 bucket for remote state. It uses local state and is applied **by hand, once**. See [bootstrap/README.md](bootstrap/README.md). The GitHub OIDC role is added here in phase 4.
- `modules/lambda/` - a Lambda function with an execution role that can only write to its own log group, a log group with 7-day retention, and JSON logging. It zips a built bundle with `archive_file`.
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

Apply runs only in GitHub Actions (phase 4). The bootstrap stack is the one exception. Locally, run only `fmt`, `validate` and `plan`.
