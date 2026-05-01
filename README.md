# bitacora-infra

Infrastructure as Code for the [Bitácora](https://github.com/jcprimo/bitacora-app-dashboard) platform —
an iOS/web classroom-incident reporting tool for K-12 educators in the US and Mexico.

This repo provisions a **Phase 1 observability stack on AWS Free Tier**: Grafana + Loki + Prometheus
on a single EC2 t2.micro instance, monitoring the production VPS at `dashboard.bitacora.cloud`.

---

## Architecture

```
                        ┌─────────────────────────────────────────┐
                        │          AWS (us-east-1)                │
                        │                                         │
                        │  ┌─────────────────────────────────┐   │
                        │  │  VPC  10.0.0.0/16               │   │
                        │  │                                 │   │
                        │  │  ┌──────────────────────────┐   │   │
                        │  │  │  public subnet            │   │   │
                        │  │  │  10.0.1.0/24              │   │   │
                        │  │  │                           │   │   │
                        │  │  │  EC2 t2.micro             │   │   │
                        │  │  │  ├─ Prometheus :9090      │   │   │
                        │  │  │  ├─ Loki        :3100     │   │   │
                        │  │  │  ├─ Grafana     :3000     │   │   │
                        │  │  │  ├─ Alertmanager:9093     │   │   │
                        │  │  │  └─ Caddy (TLS + auth)    │   │   │
                        │  │  └──────────────┬────────────┘   │   │
                        │  └─────────────────┼────────────────┘   │
                        │                    │ Elastic IP          │
                        └────────────────────┼────────────────────┘
                                             │
                          ┌──────────────────▼───────────────────┐
                          │  Hostinger VPS (dashboard.bitacora.cloud) │
                          │  Prometheus node_exporter :9100           │
                          │  Docker container metrics                  │
                          └───────────────────────────────────────┘
```

**State backend:** S3 (`bitacora-tfstate`) + DynamoDB lock table (`bitacora-tfstate-lock`).
Bootstrapped with local state, then migrated to S3 once the bucket exists.

**No NAT Gateway.** EC2 is in a public subnet with a direct IGW. NAT Gateway costs ~$32/mo —
Phase 1 budget is $0–1/mo (Free Tier). Out-of-band access via AWS SSM Session Manager, not NAT.

---

## Repo layout

```
bitacora-infra/
├── README.md                         # you are here
├── Makefile                          # plan / apply / teardown targets
├── .gitignore
│
├── bootstrap/                        # one-time: state bucket + IAM (AWS-01)
│   ├── MANUAL-STEPS.md               # pre-Terraform manual actions (root MFA, IAM user)
│   ├── main.tf                       # S3 bucket, DynamoDB table, IAM role, billing alarms
│   ├── versions.tf                   # required_version + required_providers
│   └── providers.tf                  # AWS provider (us-east-1, profile = primo)
│
├── modules/
│   ├── vpc/                          # VPC, public subnet, IGW, route table, SG (AWS-02)
│   ├── ec2-monitoring-host/          # EC2 t2.micro, EBS gp3, EIP, SSM profile (AWS-03)
│   └── observability-stack/          # Docker Compose + config-as-code for LGTM stack (AWS-04–06)
│
└── environments/
    └── phase1/                       # root module wiring vpc + ec2 + Route 53 (AWS-02–06)
        ├── main.tf                   # module calls
        ├── versions.tf               # version pinning + S3 backend (commented until AWS-01)
        └── providers.tf              # AWS provider
```

---

## Prerequisites

1. Terraform `~> 1.9` installed — [install guide](https://developer.hashicorp.com/terraform/install)
2. AWS CLI configured with profile `primo` — see [`bootstrap/MANUAL-STEPS.md`](bootstrap/MANUAL-STEPS.md)
3. AWS account with `$100` credit applied (covers ~9 months post-Free-Tier)

---

## How to apply

### First time (Phase 1 from scratch)

```bash
# Step 1 — complete all manual actions in bootstrap/MANUAL-STEPS.md

# Step 2 — bootstrap: create state bucket and IAM resources
cd bootstrap
terraform init
terraform apply
# (runs with local state)

# Step 3 — migrate state to S3
# Uncomment the backend "s3" block in environments/phase1/versions.tf, then:
cd ../environments/phase1
terraform init -migrate-state

# Step 4 — provision VPC, EC2, EIP, Route 53
terraform apply
```

### Subsequent applies (config changes)

```bash
make plan      # terraform plan for environments/phase1
make apply     # terraform apply for environments/phase1
```

---

## How to destroy (emergency teardown)

**Destroys all Phase 1 AWS resources. Estimated time: under 10 minutes.**

```bash
make teardown
```

Manual sequence if `make teardown` is unavailable:

```bash
# 1. Stop Docker stack on EC2
ssh -i ~/.ssh/monitoring-host-key ec2-user@<elastic-ip> "docker compose down"

# 2. Destroy Phase 1 resources
cd environments/phase1 && terraform destroy

# 3. Destroy bootstrap resources (state bucket last)
cd ../../bootstrap && terraform destroy
```

> **Note:** The IAM user `primo` and root MFA are **not** Terraform-managed and are not destroyed.
> See [`bootstrap/MANUAL-STEPS.md`](bootstrap/MANUAL-STEPS.md) for manual cleanup.

---

## Design decisions

- **No community VPC module.** The `terraform-aws-modules/vpc` module generates dozens of resources
  and conditionals. Phase 1 needs ~5 resources. Writing them directly is more transparent and
  demonstrates what was actually built.

- **SSM Session Manager from day one.** JC's residential IP changes on DHCP renewal. Without SSM,
  any IP change locks out SSH and Grafana. The EC2 instance profile (AWS-03) attaches
  `AmazonSSMManagedInstanceCore` — zero cost, always-on out-of-band access.

- **`force_destroy = true` on the state bucket.** Set at creation time. Adding it later requires
  state to apply, but state lives in the bucket — circular dependency. This flag lets
  `terraform destroy` empty and delete the bucket cleanly.

- **No GitHub Actions in Phase 1.** Applies happen ~once initially and infrequently after.
  Phase 2 will add OIDC-based GitHub Actions for automated plan/apply. The module structure is
  already Phase-2-compatible — no refactor needed when CI is added.

Full rationale: `docs/briefs/aws-phase1-terraform-plan.md` in [`primo-engineering-team`](https://github.com/jcprimo/primo-engineering-team).

---

## Ticket index

| Ticket | Description | Module |
|--------|-------------|--------|
| AWS-00 (BIT-249) | Repo scaffold | — |
| AWS-01 (BIT-250) | State backend, IAM, billing alarms | `bootstrap/` |
| AWS-02 (BIT-251) | VPC, subnet, IGW, SG | `modules/vpc/` |
| AWS-03 (BIT-252) | EC2, EBS, EIP, SSM profile | `modules/ec2-monitoring-host/` |
| AWS-04 (BIT-253) | Prometheus config | `modules/observability-stack/` |
| AWS-05 (BIT-254) | Loki config | `modules/observability-stack/` |
| AWS-06 (BIT-255) | Caddy TLS + Route 53 A-record | `modules/observability-stack/` + `environments/phase1/` |
