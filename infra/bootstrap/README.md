# bootstrap

Creates the S3 bucket that holds remote Terraform state for `infra/envs/*`. It has versioning, SSE-S3 encryption, blocked public access, a TLS-only policy, and `prevent_destroy`. State locking uses the S3 native lockfile, so there is no DynamoDB table.

This stack uses **local state**, because it creates the bucket that remote state lives in. It is applied **by hand, once**. It is the only exception to the rule that apply runs only in GitHub Actions.

```powershell
$env:AWS_PROFILE = 'personal'
terraform -chdir=infra/bootstrap init
terraform -chdir=infra/bootstrap plan
terraform -chdir=infra/bootstrap apply   # by hand, once
```

After apply, check that the `state_bucket_name` output matches `bucket` in `infra/envs/dev/backend.tf`.

`terraform.tfstate` in this folder is gitignored. Keep it somewhere safe. If you lose it, run `terraform import aws_s3_bucket.state <bucket>` (and import the other bucket resources too) to recover.

The GitHub OIDC role is added here in phase 4 (CI/CD).
