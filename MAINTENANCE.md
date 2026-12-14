# Maintenance

Everything in this repo that has to be checked or done by hand, in one place. Dependabot handles GitHub Actions and npm updates, except for the majors it is told to ignore (see `.github/dependabot.yml`). Those ignored majors, and everything else Dependabot doesn't cover, are listed here.

When you add a manual step anywhere in the repo, add it here too. When you do a check, update its "Last checked" date.

## Monthly checks

| Check                                                                     | Last checked | Result     |
| ------------------------------------------------------------------------- | ------------ | ---------- |
| [TypeScript 7 support in Nx and typescript-eslint](#typescript-7-support) | 2026-12-14   | Not yet    |
| [Nx pins a patched minimatch](#minimatch-override)                        | 2026-12-14   | Not yet    |
| [New Nx major](#nx-major-upgrades)                                        | 2026-12-14   | None (24)  |
| [Terraform CLI and providers](#terraform-cli-and-providers)               | 2026-12-14   | Up to date |

### TypeScript 7 support

TypeScript majors are ignored in `.github/dependabot.yml`. TypeScript 7 removed the JS compiler API that Nx and typescript-eslint call (PR #13 failed with `ts.readConfigFile is not a function`).

```sh
npm view @nx/js@latest peerDependencies.typescript
npm view typescript-eslint@latest peerDependencies.typescript
```

On 2026-12-14 these printed `^5.8.0 || ^6.0.0` and `>=4.8.4 <6.1.0`.

**When both include 7:**

1. Delete the `typescript` ignore rule in `.github/dependabot.yml`.
2. Wait for Dependabot's TypeScript 7 PR, or run `pnpm add -D typescript@^7`.
3. Run `pnpm nx run-many -t lint test typecheck build`.

### minimatch override

`pnpm-workspace.yaml` overrides `minimatch@11.0.8` with 11.0.13. nx and @nx/devkit pin exactly 11.0.8, which has a Dependabot alert (fixed in 11.0.10).

```sh
npm view nx@latest dependencies.minimatch
npm view @nx/devkit@latest dependencies.minimatch
```

On 2026-12-14 both printed `11.0.8`.

**When both are 11.0.10 or later (or a range that allows it):**

1. Delete the `overrides` block in `pnpm-workspace.yaml`.
2. Run `pnpm install`.
3. Check that `pnpm why minimatch` shows only patched versions.
4. Check that lint, test and build pass.

Do this in the same PR as the Nx update.

### Nx major upgrades

Dependabot ignores Nx majors, because they need `nx migrate`, which also rewrites config. Compare the latest Nx with `devDependencies.nx` in `package.json`:

```sh
npm view nx@latest version
```

**When the major is newer:**

```sh
pnpm nx migrate latest
pnpm install
pnpm nx migrate --run-migrations   # if migrations.json was created; delete it afterwards
pnpm nx run-many -t lint test typecheck build
```

Then check the [minimatch override](#minimatch-override) and [TypeScript 7 support](#typescript-7-support), because both depend on the Nx version.

### Terraform CLI and providers

Dependabot doesn't watch Terraform. The versions are pinned in three places:

- The CLI: `terraform_version` in `.github/actions/setup-terraform/action.yml` (1.17.3), and `required_version = "~> 1.17"` in every `versions.tf`.
- The providers: `aws ~> 6.75` and `archive ~> 2.8` in `versions.tf`, locked in `.terraform.lock.hcl` for `infra/envs/dev` and `infra/bootstrap`.

Find the latest versions on [Terraform releases](https://releases.hashicorp.com/terraform/), the [aws provider](https://registry.terraform.io/providers/hashicorp/aws/latest) and the [archive provider](https://registry.terraform.io/providers/hashicorp/archive/latest).

**To update the providers in a root module (within the pinned constraints):**

```sh
terraform -chdir=infra/envs/dev init -upgrade -backend=false
terraform -chdir=infra/envs/dev providers lock -platform=windows_amd64 -platform=linux_amd64
```

Repeat both commands for `infra/bootstrap`. Open a PR and check that the CI plan shows no unexpected changes. Bootstrap isn't planned in CI: run `terraform -chdir=infra/bootstrap plan` by hand.

**For a new CLI version:** update `terraform_version` in the action. If it's a new minor or major, also update `required_version` in every `versions.tf`.

## When something happens

### After every hand apply of `infra/bootstrap`

Bootstrap state is local only (`infra/bootstrap/terraform.tfstate`, gitignored). Copy it somewhere safe after each apply. Losing it means importing every resource again (see `infra/bootstrap/README.md`).

### When the Lambda runtime moves to a new Node major

Check [Lambda runtimes](https://docs.aws.amazon.com/lambda/latest/dg/lambda-runtimes.html) for the `nodejs24.x` deprecation date. Change all of these in one PR:

- `.nvmrc`
- `engines.node` in `package.json`
- `@types/node` in `package.json`. Its majors are ignored in `.github/dependabot.yml`, so bump it by hand.
- `runtime` default in `infra/modules/lambda/variables.tf`
- esbuild `target` in `apps/greeter-lambda/package.json`
- `node-version` comes from `.nvmrc` in CI, so CI needs no change.

### When a Dependabot command gets no reaction

`@dependabot rebase` (or `recreate`) is sometimes ignored: there's no 👀 reaction and no "Dependabot Updates" run in Actions. Post the comment again.
