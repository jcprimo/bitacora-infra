# environments/phase1/main.tf
# -----------------------------------------------------------------------------
# Phase 1 root module: wires vpc, ec2-monitoring-host, and observability-stack
# into a single deployable environment.
#
# Apply order:
#   1. bootstrap/ apply + state migration  (AWS-01)
#   2. Uncomment S3 backend in versions.tf, run: terraform init -migrate-state
#   3. terraform apply here                (AWS-02 through AWS-06)
#
# Module call schedule:
#   module "vpc"                 — AWS-02 (BIT-251): VPC, subnet, IGW, SG
#   module "ec2_monitoring_host" — AWS-03 (BIT-252): EC2, EBS, EIP, SSM profile
#   aws_route53_record           — AWS-06 (BIT-255): A-record for monitoring host
#
# Destroy order (Terraform DAG handles this automatically):
#   Route 53 A-record
#   EIP association
#   EC2 instance
#   Security group
#   Subnet, IGW, route table
#   VPC
#   IAM instance profile (ec2 module)
# -----------------------------------------------------------------------------

# Module calls land here as AWS-02, AWS-03, AWS-06 execute.
