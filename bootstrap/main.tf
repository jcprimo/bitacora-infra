# bootstrap/main.tf
# -----------------------------------------------------------------------------
# One-time bootstrap: creates the Terraform state backend resources and
# supporting IAM + billing guardrails.
#
# Run order:
#   1. Complete bootstrap/MANUAL-STEPS.md (root MFA, IAM user primo, AWS CLI)
#   2. terraform init && terraform apply  (local state)
#   3. terraform init -migrate-state      (after this apply creates the bucket)
#
# Resources (land in AWS-01):
#   aws_s3_bucket                 — state bucket (versioned, SSE-S3, public-access blocked)
#   aws_s3_bucket_versioning      — versioning config for state bucket
#   aws_s3_bucket_server_side_encryption_configuration
#   aws_s3_bucket_public_access_block
#   aws_s3_bucket_lifecycle_configuration — expire noncurrent versions after 90 days
#   aws_dynamodb_table            — lock table (LockID hash key, PAY_PER_REQUEST)
#   aws_iam_role                  — terraform-runner (assumed by GitHub Actions in Phase 2)
#   aws_iam_role_policy_attachment
#   aws_cloudwatch_metric_alarm   — billing alarm at $10/mo
#   aws_budgets_budget            — hard cap with SNS notification
#
# CRITICAL: force_destroy = true on the state bucket is set in AWS-01.
# Do not remove it — it allows `terraform destroy` to empty + delete the bucket
# without a manual `aws s3 rm s3://bitacora-tfstate --recursive` pre-step.
# -----------------------------------------------------------------------------

# Resources land here in AWS-01 (BIT-250).
