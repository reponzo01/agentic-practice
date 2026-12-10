# Backend blocks can't use variables. The bucket comes from infra/bootstrap
# (output state_bucket_name).
terraform {
  backend "s3" {
    bucket       = "agentic-practice-tfstate-631181583724-us-east-2"
    key          = "envs/dev/terraform.tfstate"
    region       = "us-east-2"
    encrypt      = true
    use_lockfile = true
  }
}
