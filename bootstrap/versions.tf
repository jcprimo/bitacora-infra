terraform {
  required_version = "~> 1.9"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # Bootstrap runs with LOCAL state until the S3 bucket exists.
  # After AWS-01 apply, run:
  #   terraform init -migrate-state
  # to move state into S3 and delete the local .tfstate files.
  #
  # No backend block here — bootstrap creates the backend resources.
}
