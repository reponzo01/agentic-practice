# infra

Terraform for this repo. This folder is not a pnpm workspace package.

Planned layout (phase 2):

- `bootstrap/` - one-time state bucket and GitHub OIDC role (applied by hand once)
- `modules/` - reusable modules (e.g. the Lambda module)
- `envs/dev/` - the dev environment root module

Apply runs only in GitHub Actions. Locally, run `fmt`, `validate` and `plan` only.
