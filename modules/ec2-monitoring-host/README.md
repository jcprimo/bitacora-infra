# module: ec2-monitoring-host

**Ticket:** AWS-03 (BIT-252)
**Status:** Not yet implemented — scaffold only.

---

## What this module provisions

- `aws_instance` — EC2 t2.micro (Amazon Linux 2023), EBS gp3 root volume 20 GiB, `delete_on_termination = true`
- `aws_eip` — Elastic IP for stable DNS target
- `aws_eip_association` — binds EIP to instance (separate resource, not inline)
- `aws_key_pair` — imported from `~/.ssh/monitoring-host-key.pub`
- `aws_iam_instance_profile` — attaches `AmazonSSMManagedInstanceCore` policy
- `aws_iam_role` — assumed by EC2 (`ec2.amazonaws.com`)
- `aws_iam_role_policy_attachment` — `AmazonSSMManagedInstanceCore`

## Why SSM from day one

JC's residential IP changes on DHCP renewal. Without SSM Session Manager, any IP change
locks out both SSH and Grafana until the SG is updated via the console. The instance profile
provides an always-on out-of-band shell that bypasses the SG entirely and costs nothing.

Without this: a DHCP renewal at 2am becomes a console scramble.

## EIP association pattern

```hcl
# Use aws_eip_association — not inline associate_with_instance.
# Inline association cannot be managed independently during destroy,
# causing "address is already associated" errors on re-apply.
resource "aws_eip_association" "monitoring_host" {
  instance_id   = aws_instance.monitoring_host.id
  allocation_id = aws_eip.monitoring_host.id
}
```

## Inputs

| Name | Type | Description |
|------|------|-------------|
| `subnet_id` | `string` | Public subnet ID (from vpc module) |
| `security_group_id` | `string` | SG ID (from vpc module) |
| `key_name` | `string` | EC2 key pair name |
| `instance_type` | `string` | EC2 instance type (default: `t2.micro`) |
| `root_volume_size_gb` | `number` | EBS root volume size in GiB (default: `20`) |
| `tags` | `map(string)` | Tags applied to all resources |

## Outputs

| Name | Description |
|------|-------------|
| `instance_id` | EC2 instance ID |
| `public_ip` | Elastic IP address |
| `instance_profile_name` | IAM instance profile name |
