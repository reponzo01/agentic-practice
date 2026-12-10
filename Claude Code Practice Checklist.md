# Claude Code Practice Checklist

Dec 9, 2026 · @Emanuel Vargas

## One-time setup

- [x] Claude Pro/Max subscription (or Console account); VS Code 1.94+
- [x] Install the "Claude Code" extension (Anthropic), sign in, find the Spark icon in the editor toolbar
- [x] Install Node LTS, pnpm, Git, `gh`, AWS CLI v2, Terraform
- [x] AWS: $5 budget alert; non-root IAM/Identity Center user for local work
- [x] GitHub: private repo `agentic-practice`; `gh auth login`
- [x] Copy the starter CLAUDE.md into the repo root

## Every session

1. New branch for the phase (`git switch -c phase-N-name`)
2. **Explore:** Plan mode on; ask Claude to read the relevant code and ask questions. No edits.
3. **Plan:** ask for a plan; add inline comments in the plan document; approve only when no ambiguity is left.
4. **Implement:** small steps, review each diff.
5. **Verify:** `pnpm nx affected -t lint test build` (plus `terraform fmt/validate/plan` for infra). Ask Claude to report the results.
6. **Commit and PR:** ask for a descriptive commit message; push; watch the pipeline.
7. If the session gets long: ask Claude to save plan and progress to a markdown file, `/clear`, then reload it.

## Phases

- [ ] **0. Workspace.** Plan an Nx TypeScript monorepo (`apps/`, `libs/`, `infra/`; pnpm, strict TS, ESLint, Prettier, Vitest). Then run `/init` and merge with the starter CLAUDE.md.
- [ ] **1. Lambda.** Greeter Lambda with config from event + env defaults, zod validation, logic in `libs/`, esbuild bundle, Vitest tests (defaults, overrides, invalid input).
- [ ] **2. Terraform.** Bootstrap state bucket (apply by hand once); Lambda module with least-privilege IAM, 7-day log retention, tags. Claude runs fmt, validate, plan only.
- [ ] **3. Step Function.** Standard state machine invoking the Lambda; Retry/Catch, Fail state, CloudWatch logging, ASL loaded via `templatefile()`, ASL test.
- [ ] **4. CI/CD.** PR workflow: `nx affected` lint/test/build + terraform plan. Main workflow: apply behind an approval environment. GitHub OIDC, no static keys, pinned action versions.
- [ ] **5. Hardening.** Ask for a read-only senior review (security, IAM scope, Terraform, test gaps, CI speed); fix the top two findings.
- [ ] **6. Angular (later).** Static SPA on S3 + CloudFront instead of ECS; compare cost first, then plan and build.

## Guardrails and commands

- Only GitHub Actions runs `terraform apply`. Claude never runs apply, destroy, or write-style AWS CLI calls.
- Stay on Manual or Plan permission mode for your first sessions; allowlist safe commands with `/permissions`.
- No static AWS keys in the repo or workflows. Ask before adding anything that bills hourly (NAT gateway, ECS/Fargate, RDS, ALB).
- Keep CLAUDE.md short; if Claude ignores a rule, shorten the file rather than adding more.

| Command | What it does |
| --- | --- |
| `/init` | Generates a starter CLAUDE.md from the repo |
| `/plan` | Enters plan mode (also Shift+Tab to cycle modes) |
| `/context` | Shows what Claude has loaded (confirms CLAUDE.md) |
| `/permissions` | Allowlist or deny commands |
| `/clear` | Resets the conversation context |
| `@file` | Mentions a file (or line range) in your prompt |
