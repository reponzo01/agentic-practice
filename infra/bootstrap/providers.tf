provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      project    = var.project
      env        = "shared"
      managed_by = "terraform"
    }
  }
}
