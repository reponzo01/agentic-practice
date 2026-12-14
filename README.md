# agentic-practice

Nx + pnpm TypeScript monorepo: AWS Lambda and Step Functions deployed with Terraform, with an Angular app planned later.

| Folder   | Contents                                 |
| -------- | ---------------------------------------- |
| `apps/`  | Deployables (Lambdas now, Angular later) |
| `libs/`  | Shared, tested code                      |
| `infra/` | Terraform                                |

## Setup

```sh
nvm use          # Node 24 (see .nvmrc)
corepack enable  # uses the pnpm version pinned in package.json
pnpm install
```

## Common commands

```sh
pnpm nx affected -t lint test build
pnpm nx run-many -t lint test build
pnpm nx format:check
pnpm nx graph
```

## Maintenance

Manual and periodic checks (ignored Dependabot majors, the minimatch override, Terraform versions, bootstrap state backups) are listed in [MAINTENANCE.md](MAINTENANCE.md).
