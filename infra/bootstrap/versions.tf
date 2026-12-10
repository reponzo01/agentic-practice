terraform {
  required_version = "~> 1.17"

  # Local state on purpose: this stack creates the remote state bucket.
  # Keep terraform.tfstate safe (it is gitignored).

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.75"
    }
  }
}
