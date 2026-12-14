# Progress and plan (reload after /clear)

Read this file and `CLAUDE.md` first. The phase list is in `Claude Code Practice Checklist.md`. Last updated 2026-12-14.

## Status

| Phase        | State                                                        |
| ------------ | ------------------------------------------------------------ |
| 0. Workspace | Done. PR #1 merged.                                          |
| 1. Lambda    | Done. PR #2 merged.                                          |
| 2. Terraform | Done. PR #3 merged.                                          |
| 3. Step Fn   | Done. PR #4 merged.                                          |
| 4. CI/CD     | Done. PRs #5 and #6 merged. The dev stack is deployed by CI. |
| 5. Hardening | Done. PR #9 merged.                                          |
| 6. Angular   | Not started.                                                 |

The dev stack is deployed only by `.github/workflows/deploy.yml`, after approval in the `dev` environment.

## Phase 5 outcome (hardening)

- Review on 2026-12-13. The user picked #1 and #2 to fix. The rest is a backlog for later:
  - 3: admins can push to `main`, and the deploy job doesn't run tests.
  - 4: bootstrap state is local only.
  - 5: plans are public (step summary and artifact) because the repo is public.
  - 6: no tflint/trivy.
  - 7: no `terraform test` with mock providers.
  - 8: no test of the built bundle (`dist/handler.mjs`).
  - 9: no smoke execution after deploy.
  - 10: the `greeting.failed` branch is untested, and there are no coverage thresholds.
  - 11: `infra:validate` takes 25–29 s; module inits probably skip the plugin cache because modules have no lock files.
  - 12: the terraform job runs on docs-only PRs.
  - 13: `test` dependsOn `^build` isn't needed.
- #1, permissions boundary:
  - `infra/bootstrap/role-boundary.tf` creates `agentic-practice-dev-role-boundary`.
  - The deploy role's `CreateRole`, `PutRolePolicy`, `DeleteRolePolicy` and `PutRolePermissionsBoundary` require `iam:PermissionsBoundary` = that ARN.
  - `DeleteRolePermissionsBoundary` is not granted.
  - Both modules take a required `permissions_boundary`. `envs/dev` builds the ARN from its name (no data source, so no new plan-role permissions).
  - Access Analyzer `validate-policy` found nothing in the boundary or the new write policy.
  - Expected plans: bootstrap 1 to add and 1 to change; dev 2 roles changed in place (plus the Windows-only Lambda hash noise).
  - Rollout (done 2026-12-13): the user applied bootstrap by hand from the branch and merged PR #9. The CI deploy then attached the boundaries (0 added, 2 changed).
  - Checked after deploy (read-only, plus one execution):
    - Both stack roles carry the boundary, and it is used by 2 roles as a boundary.
    - `simulate-principal-policy` on the deploy role:
      - `CreateRole` and `PutRolePolicy` are denied with no boundary or with `AdministratorAccess`, and allowed with ours.
      - `DeleteRolePermissionsBoundary`, `CreatePolicyVersion` and `DeletePolicy` on the boundary are denied.
    - An execution with `{"name":"Ada","repeat":2}` → SUCCEEDED.
- #2, GitHub security, set with `gh api` on 2026-12-13:
  - Secret scanning and push protection are on, with 0 alerts.
  - Dependabot alerts and security updates are on. 2 low alerts, both dev-only: esbuild <0.28.1 (Windows dev server) and minimatch 11.0.6–11.0.9 (transitive).
  - `sha_pinning_required` is on.
  - `dependabot.yml` now covers npm: weekly, 7-day cooldown, nx and `@nx/*` grouped with their majors ignored.
  - The dependency graph reads the two-document pnpm 12 lockfile fully (SBOM: 533 packages), so no `pnpm audit` fallback is needed.

## Phase 4 outcome (CI/CD)

- Decisions (2026-12-12):
  - Make the repo public, because environment required reviewers and branch protection need a public repo on the Free plan.
  - Dependabot for actions, and branch protection on `main`.
  - OIDC lives in `infra/bootstrap/github-oidc.tf` with two roles:
    - `agentic-practice-gha-plan`: read-only, trusts `pull_request` and `ref:refs/heads/main`. Plans run with `-lock=false`.
    - `agentic-practice-gha-deploy`: trusts only `environment:dev`, scoped to `agentic-practice-dev-*` resources and the `envs/dev` state key.
  - The role ARNs are hardcoded in the workflows (not secrets).
  - Deploy applies the saved plan, uploaded with the zip as an artifact. Apply is skipped when `-detailed-exitcode` reports no changes.
- Actions are pinned by SHA (checkout v7.0.1, pnpm/action-setup v6.1.1, setup-node v7.2.0, cache v6.1.0, nx-set-shas v5.1.0, setup-terraform v4.0.1 with Terraform 1.17.3, configure-aws-credentials v6.3.2, upload-artifact v7.0.2, download-artifact v8.0.2). Shared setup is in `.github/actions/setup-workspace` and `setup-terraform`.
- Checked locally: `actionlint` 1.7.12 via Docker (`docker run --rm -v "${PWD}:/repo" --workdir /repo rhysd/actionlint:1.7.12`). It's clean.
- Done (2026-12-12):
  - Bootstrap applied (and re-applied for the immutable OIDC subject).
  - The repo is public.
  - The `dev` environment has a required reviewer (reponzo01) and allows deploys from `main` only.
  - Branch protection on `main`: a PR with 0 approvals, the `nx affected` and `terraform` checks (strict), conversation resolution, no force pushes or deletions, admins not enforced.
  - PR #5: all checks pass, PR plan = 9 to add.
- First deploy (PR #5): it created 8 of 9 resources, then failed on the state machine. Both roles lacked `states:ValidateStateMachineDefinition`, which AWS authorizes on `stateMachine:*`. Once the Lambda ARN is known, the provider calls it during plan too, so it's in the shared read policy. PR #6 fixed it, and that deploy added the state machine (1 to add, 0 to change).
- The rest of the hand-written read list was enough: the plan role refreshes the whole stack.
- Linux CI builds produce the same zip each time, so deploys show no Lambda change when the code hasn't changed. Locally on Windows, a plan always shows a `source_code_hash` change. Only the CI plan matters.
- Deployed stack checked on 2026-12-12 (read-only, plus one execution):
  - Lambda: `nodejs24.x`, arm64, JSON logs.
  - State machine: STANDARD and ACTIVE, logging level ALL, `includeExecutionData=false`.
  - Both log groups keep logs for 7 days, and the tags are `project`/`env`/`managed_by`.
  - Execution with `{"name":"Ada","repeat":2}` → SUCCEEDED in about 0.5 s, with the expected output.
  - Lambda logs are one JSON `greeting.created` line with `nameLength` and no name. The Step Functions logs hold event types and resource details only. "Ada" appears in neither log group.
- Phase 5 candidates:
  - A permissions boundary on roles the deploy role creates. Done in phase 5.
  - The deploy role's `stateMachine:*` validate grant. The phase 5 review kept it: it only checks a definition and changes nothing.

## Phase 3 outcome

- Decisions: the ASL lives in the new app `apps/greeter-workflow` (`scope:greeter,type:app`, no build), uses JSONata, and its execution input is the greeter event, forwarded unchanged.
- `src/greeter.asl.json`: a Task (`lambda:invoke`, 30 s timeout) with:
  - Retry on the 4 `Lambda.*` service errors (3 attempts, backoff 2, FULL jitter).
  - Catch: `InvalidGreetingInputError` → Fail `InvalidInput`; `States.ALL` → Fail `GreetingFailed`.
- Tests (14): `render-template.ts` mimics `templatefile` and rejects `%{`, `$${` and expressions. `asl-validator` 4.0 (CJS, no types; see `src/types/asl-validator.d.ts`) validates the definition. Catch names come from greeter-core's error classes.
- `infra/modules/step-function`:
  - STANDARD type, log group `/aws/vendedlogs/states/<name>` (7 days), `include_execution_data = false`, level ALL.
  - Trust policy with `aws:SourceAccount` and `aws:SourceArn`. The ARN is built from parts to avoid a cycle.
  - The log-delivery actions use `*` (AWS requires it; there's a comment).
- `infra/project.json`: implicit dependency on greeter-workflow, and validate covers the new module.
- Server-side check, run on 2026-12-11 against the rendered definition with the real dev Lambda ARN: `aws stepfunctions validate-state-machine-definition --type STANDARD` → `OK`, no diagnostics. It's a manual, read-only check, not part of CI.

## Phase 2 outcome

- Decisions: profile `personal`, `us-east-2`, `arm64`, `archive_file` zip, committed `terraform.tfvars` (narrow `.gitignore` exceptions), S3 native lockfile, OIDC deferred to phase 4. Pins: Terraform `~> 1.17`, aws `~> 6.75`, archive `~> 2.8`. The root lock files cover windows_amd64 and linux_amd64.
- State bucket: `agentic-practice-tfstate-631181583724-us-east-2`, hardcoded in `infra/envs/dev/backend.tf`.
- Lambda trust policy has no `aws:SourceAccount` condition, because it isn't confirmed that Lambda execution roles support it.
- `infra/project.json` has the targets `fmt-check`, `validate` and `plan` (plan depends on the greeter build).
- A throwaway local-backend plan of envs/dev showed 4 to add (log group, role, inline policy, function), all checked.
- CLAUDE.md updated (`f78fd3c`): bootstrap gets OIDC in phase 4; `infra/project.json` is the one project.json.

## Environment (Windows)

- Node 24.21 is active through nvm (`nvm use 24`). pnpm 12.28 comes from Corepack (`corepack enable` was run for Node 24). Terraform 1.17.3, AWS CLI v2, and `gh` signed in as `reponzo01`. Remote: `github.com/reponzo01/agentic-practice`.
- PowerShell is the main shell. Use Bash for heredocs (commit messages, PR bodies). PowerShell adds a trailing newline when piping `""` into native commands.
- Nx runs worked well with `$env:NX_DAEMON='false'`.

## What exists

- Nx 24.1 "TS solution" setup: pnpm workspaces `apps/*` and `libs/*` with TS project references. Packages are named `@agentic-practice/<name>` and depend on each other through `workspace:*`. TS 6.0, ESLint 10 (flat config), Prettier, Vitest 5, `@nx/esbuild`. No Nx Cloud.
- Strict TS on top of `strict`: `noUncheckedIndexedAccess`, `exactOptionalPropertyTypes`, `noPropertyAccessFromIndexSignature`, `verbatimModuleSyntax`. ESM everywhere.
- `libs/greeter-core`: `resolveConfig(event, env)` (zod) and `greet(config)`, with 43 tests.
- `apps/greeter-lambda`: thin `handler(event)`, with 5 tests. esbuild writes the bundle to `apps/greeter-lambda/dist/handler.mjs`.
- `apps/greeter-workflow`: the ASL for the greeter state machine, with 14 tests. It has no build.
- `infra/`: `bootstrap/`, `modules/lambda/`, `modules/step-function/`, `envs/dev/` and `project.json`. See `infra/README.md`. It is not a pnpm package.
- To preview the dev plan before the bucket exists, use a gitignored `backend_override.tf` with a local backend and `TF_DATA_DIR` in the scratchpad, then delete the override.

## Lambda contract (input for phases 2 and 3)

- Artifact: zip the contents of `apps/greeter-lambda/dist/` (`handler.mjs` plus its `.map`). Run `pnpm nx build @agentic-practice/greeter-lambda` first.
- Runtime `nodejs24.x`, handler `handler.handler`, architecture: open question (arm64 is cheaper).
- Env: `GREETER_DEFAULT_NAME|GREETING|REPEAT|UPPERCASE` (optional; built-in defaults are `World`, `Hello`, `1`, `false`) and `NODE_OPTIONS=--enable-source-maps`.
- Turn on the Lambda JSON log format (`logging_config { log_format = "JSON" }`). The handler logs plain objects and never the event or the name.
- Thrown error names, for Step Functions Catch in phase 3: `InvalidGreetingInputError` (bad event; don't retry) and `InvalidGreeterConfigError` (bad env).
- Input: `{ name?, greeting?, repeat? (1–10), uppercase? }`, a strict object. Output: `{ message, greetings, config }`.

## Decisions made

- Invalid input throws named errors, and those errors never contain the input values.
- Precedence: event > env > built-in.
- Logging uses plain `console` plus Lambda's native JSON format. No Powertools.
- The bundle is minified with a source map, about 456 KB, mostly zod. `zod/mini` is a later option.
- Boundary rules and how they are enforced are written down in `CLAUDE.md` (see the "Boundary rules" bullet).

## Lessons learned (don't rediscover)

- pnpm 12 uses `allowBuilds` in `pnpm-workspace.yaml` (not `onlyBuiltDependencies`). Approve a package with `pnpm approve-builds <pkg>`.
- `@nx/esbuild` reads `outExtension` only from inside `esbuildOptions`. The `configuration` generator ignores `--main`.
- An app's `tsconfig.lib.json` must write to `out-tsc/`. Otherwise `typecheck` puts `.d.ts` files into `dist/`.
- After adding a project or a workspace dependency, run `pnpm nx sync`. Tasks fail when the workspace is out of sync.
- `@nx/enforce-module-boundaries` doesn't flag a package import it can't resolve to a project. See `CLAUDE.md`.
- GitHub OIDC `sub` for this repo uses the immutable form `repo:reponzo01@13502532/agentic-practice@1490810328:<context>`, not `repo:owner/name:...`. Check with `gh api repos/<owner>/<name>/actions/oidc/customization/sub`.
- Nx 24 keeps its cache in a per-user `~/.nx/<workspace-id>/cache`, not `.nx/cache`. CI sets `NX_CACHE_DIRECTORY=.nx/cache` and caches `.nx/cache` and `.nx/workspace-data` (the task DB), keyed per job.
- `CLAUDE.md` and the checklist are in `.prettierignore` on purpose. `nx format:check` covers everything else.
- Manual and periodic checks live in `MAINTENANCE.md`. When a change creates a new manual step, add it there.
- Dependabot (learned 2026-12-14, PRs #10–#20):
  - Groups: Dependabot picks the most specific matching group, not the first. A group without `patterns` outranks `@nx/*`, so the catch-all group needs `patterns: ['*']` plus `exclude-patterns: ['nx', '@nx/*']`.
  - `cooldown` with pnpm re-resolves the whole lockfile with a minimum release age, which downgraded packages younger than the window. It was removed.
  - Don't set `commit-message.prefix: Bump`: titles already start with "Bump".
  - Ignored majors (nx/@nx, `@types/node`, typescript) are checked by hand; see `MAINTENANCE.md`.
  - Security updates can't fix a transitive dependency that its parent pins to an exact version: nx pins minimatch 11.0.8. Use a pnpm `overrides` entry for the exact bad version.
  - TypeScript 7's main entry exports only a version number; the compiler API is under `typescript/unstable/*`. Nx 24 and typescript-eslint 8 fail with `ts.readConfigFile is not a function`.
  - A PR branch that is behind `main` (but not conflicting) isn't rebased automatically. `@dependabot rebase` is sometimes ignored: no 👀 reaction and no "Dependabot Updates" run. Posting it again worked.
  - To check that a jsonc-eslint-parser upgrade works, add an unused dependency to `libs/greeter-core/package.json`: `@nx/dependency-checks` must fail lint. pnpm installs it into the lockfile, so revert both files.

## Phase 2 plan inputs (Terraform)

From the checklist and `CLAUDE.md`:

- `infra/bootstrap`: an S3 state bucket. **The user applies it by hand, once.** CLAUDE.md says the bootstrap also holds the GitHub OIDC role, but the checklist lists OIDC under phase 4 (CI/CD).
- `infra/modules/lambda`: least-privilege IAM role (logs for its own log group only), a CloudWatch log group with 7-day retention, and the tags `project`, `env` and `managed_by=terraform`.
- `infra/envs/dev`: root module using the S3 backend.
- Claude runs only `fmt`, `validate` and `plan`. Never `apply` or `destroy`, and only read-only AWS CLI calls.
- Pin the Terraform and provider versions. Stay within the free tier, with no hourly-billed resources.
- Planned in phase 0: give `infra/` a `project.json` with `nx:run-commands` targets (`fmt`, `validate`, `plan`), so that `nx affected` notices Terraform changes.

Open questions for the user at the start of phase 2:

- AWS region and the local AWS CLI profile name.
- State locking: the S3 native lockfile (`use_lockfile = true`, no DynamoDB) is recommended.
- How to zip the Lambda: Terraform `archive_file` from `dist/`, or zip it in CI.
- OIDC role: in `bootstrap` now, or in phase 4.
- Lambda architecture: arm64 or x86_64.
- State bucket name: S3 bucket names are global, so it needs a unique suffix.

## Session workflow (from the checklist)

Plan mode first, then wait for approval. Work in small steps. Verify with `pnpm nx affected -t lint test typecheck build` plus `terraform fmt/validate/plan`. Then commit and open a PR. Ask before committing and pushing unless the user has already said to.
