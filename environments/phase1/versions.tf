terraform {
  required_version = "~> 1.9"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # S3 backend — UNCOMMENT after bootstrap/main.tf apply creates the bucket (AWS-01).
  # Then run: terraform init -migrate-state
  #
  # backend "s3" {
  #   bucket         = "bitacora-tfstate"
  #   key            = "phase1/terraform.tfstate"
  #   region         = "us-east-1"
  #   dynamodb_table = "bitacora-tfstate-lock"
  #   encrypt        = true
  # }
}
