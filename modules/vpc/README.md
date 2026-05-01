# module: vpc

**Ticket:** AWS-02 (BIT-251)
**Status:** Not yet implemented — scaffold only.

---

## What this module provisions

- `aws_vpc` — 10.0.0.0/16, DNS hostnames enabled
- `aws_subnet` — 10.0.1.0/24 public subnet in `us-east-1a`
- `aws_internet_gateway` — attached to the VPC
- `aws_route_table` — default route to IGW
- `aws_route_table_association` — associates subnet with route table
- `aws_security_group` — allows SSH (22) and Grafana (3000) from JC's IP; allows all egress

## Why no community VPC module

`terraform-aws-modules/vpc/aws` generates 40+ resources and conditionals for features Phase 1
does not need (NAT Gateway, multiple AZs, private subnets, flow logs). Writing the 5 resources
directly is more transparent and demonstrates exactly what was built.

## Inputs

| Name | Type | Description |
|------|------|-------------|
| `vpc_cidr` | `string` | VPC CIDR block (default: `10.0.0.0/16`) |
| `public_subnet_cidr` | `string` | Public subnet CIDR (default: `10.0.1.0/24`) |
| `allowed_ssh_cidr` | `string` | CIDR allowed to reach SSH and Grafana (JC's IP) |
| `tags` | `map(string)` | Tags applied to all resources |

## Outputs

| Name | Description |
|------|-------------|
| `vpc_id` | VPC ID |
| `public_subnet_id` | Public subnet ID |
| `security_group_id` | Monitoring host SG ID |
