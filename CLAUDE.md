# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

Practice monorepo: TypeScript AWS Lambda + Step Functions, deployed with Terraform and GitHub Actions. Angular app planned later.

## Layout
- `apps/<name>` - deployable apps (Lambdas now, Angular later)
- `libs/<name>` - shared, pure, testable code (business logic lives here, not in handlers)
- `infra/` - Terraform (`infra/bootstrap` = one-time state bucket, applied by hand; GitHub OIDC role added in phase 4; `infra/modules/*`; `infra/envs/*`)
- `.github/workflows/` - CI/CD

## Toolchain
- Node 24 (`.nvmrc`, matches the Lambda runtime; `engines` enforces it): run `nvm use` first. pnpm 12 via `packageManager`.
- pnpm blocks dependency install scripts. Allow one with `pnpm approve-builds <pkg>` (writes `allowBuilds` in `pnpm-workspace.yaml`); don't allow everything.

## Commands (run from repo root, pnpm + Nx)
- Install: `pnpm install`
- Lint / test / typecheck / build everything affected: `pnpm nx affected -t lint test typecheck build`
- One project (name = package name): `pnpm nx test @agentic-practice/<name>` / `pnpm nx build @agentic-practice/<name>`
- Single test file / test name: `pnpm nx test @agentic-practice/<name> -- src/lib/foo.spec.ts` / `... -- -t "test name"`
- Format: `pnpm nx format:check` / `pnpm nx format:write`
- Inspect a project's inferred targets: `pnpm nx show project @agentic-practice/<name>`
- Terraform checks: `terraform fmt -check -recursive infra && terraform -chdir=infra/envs/dev validate`
- Terraform preview: `terraform -chdir=infra/envs/dev plan`

## Workspace architecture
- Nx "TS solution" setup: every app/lib is a pnpm workspace package named `@agentic-practice/<name>`. To use a lib, add `"@agentic-practice/<lib>": "workspace:*"` to the consumer's package.json and import by package name. There are no tsconfig path aliases.
- Targets (lint/test/typecheck/build) are inferred by Nx plugins from config files; apps/libs have no project.json. The one exception is `infra/project.json` (Nx project `infra`: `fmt-check`, `validate`, `plan` via `nx:run-commands`). TS project references are kept in sync by `nx sync` (runs automatically before build/typecheck).
- During development, imports resolve to the lib's `src/index.ts` through the `@agentic-practice/source` export condition (`customConditions` in tsconfig.base.json), not to `dist`.
- Create projects with generators, always with tags:
  `pnpm nx g @nx/js:lib libs/<name> --bundler=tsc --linter=eslint --unitTestRunner=vitest --tags="scope:<greeter|shared>,type:lib"`
- Boundary rules: `type:app` → `type:lib` only; libs never import apps; `scope:greeter` → greeter + shared; `scope:shared` → shared only.
  Enforcement has gaps, so follow the rules when adding dependencies, not just when lint passes:
  - Lint (`@nx/enforce-module-boundaries`) blocks relative imports across projects, and applies the tag rules to package imports it can resolve to a project.
  - A lib can't import an app: apps have no `exports` and aren't in libs' `package.json`, so `tsc` fails with TS2307. Don't add `exports` to apps.
  - Cross-project imports work only through a `workspace:*` dependency; add one only if the tag rules allow it.
- ESM everywhere (`"type": "module"`, `module: nodenext`): relative imports need `.js` extensions; use `import type` for types (`verbatimModuleSyntax`).
- Strict TS goes beyond `strict`: `noUncheckedIndexedAccess` (indexed access is `T | undefined`), `exactOptionalPropertyTypes` (don't assign `undefined` to `foo?:` props), `noPropertyAccessFromIndexSignature` (use `obj['key']`).
- `infra/` is not a pnpm package. CLAUDE.md and the checklist are in `.prettierignore` on purpose.

## Rules
- Before saying a task is done, run lint, test and build for what you changed and report the results.
- New or changed behavior needs tests (Vitest). Write the failing test first when fixing a bug.
- TypeScript strict mode. No `any` without a comment explaining why. Validate all external input (event payloads, env vars) with zod.
- Handlers stay thin: parse input, call a function in `libs/`, return the result.
- Lambda bundles use esbuild via Nx (`format: esm`, `platform: node`, `target: node24`). Do not commit build output or `node_modules`.
- Use structured JSON logging. Never log secrets or full event payloads.

## Terraform and AWS
- NEVER run `terraform apply`, `terraform destroy`, or any AWS CLI command that creates, changes or deletes resources. Apply happens only in GitHub Actions. `plan`, `validate`, `fmt` and read-only AWS CLI calls (`describe`, `list`, `get`) are fine.
- Least-privilege IAM: no `*` actions or resources unless justified in a comment.
- Tag every resource (`project`, `env`, `managed_by=terraform`). Set CloudWatch log retention (7 days).
- Pin provider and action versions. CI authenticates to AWS with GitHub OIDC; never add static AWS keys to the repo or workflows.
- Stay within AWS free tier: serverless only (Lambda, Step Functions, S3, CloudWatch). Ask before adding anything that bills hourly (NAT gateway, ECS/Fargate, RDS, ALB).

## Workflow
- Work on a branch per phase; small commits with imperative messages (e.g. `Add greeter lambda config validation`).
- For anything touching multiple files or infra, propose a plan first and wait for approval.
- If requirements are ambiguous, ask instead of guessing.
- Manual and periodic checks live in `MAINTENANCE.md`. When a change adds one (an ignored major, an override, a by-hand step), add it there.
- Do not edit this file unless asked; suggest changes instead.
