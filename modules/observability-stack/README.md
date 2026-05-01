# module: observability-stack

**Tickets:** AWS-04 through AWS-06, AWS-09 through AWS-13 (BIT-253–255, BIT-258–262)
**Status:** Not yet implemented — scaffold only.

---

## What lives here

This module is **config-as-code, not Terraform resources.** It contains the Docker Compose
configuration and all service configs for the LGTM-lite observability stack deployed on the
EC2 monitoring host.

```
modules/observability-stack/
├── docker-compose.yml          # Prometheus, Loki, Grafana, Alertmanager, Caddy
├── prometheus/
│   ├── prometheus.yml          # scrape targets (VPS node_exporter, Docker metrics)
│   ├── rules/
│   │   ├── recording.yml       # pre-computed queries (AWS-09)
│   │   └── alerts.yml          # multi-burn-rate SLO alerts (AWS-10–11)
├── loki/
│   └── loki-config.yaml        # retention, storage (local filesystem)
├── alertmanager/
│   └── alertmanager.yml        # routing tree, PagerDuty/Slack receivers (AWS-12)
├── grafana/
│   ├── provisioning/
│   │   ├── datasources/        # Prometheus + Loki auto-provisioned
│   │   └── dashboards/         # dashboard JSON provisioning
│   └── dashboards/
│       └── bitacora-overview.json  # main SLO dashboard (AWS-13)
└── caddy/
    └── Caddyfile               # TLS termination + basic auth for Grafana (AWS-06)
```

## Why not Terraform resources

Prometheus config changes are `docker compose up --force-recreate` operations — not
infrastructure changes. Mixing config updates into `terraform apply` via `null_resource` +
`remote-exec` means running Terraform for every alert rule tweak. Wrong tool.

The Docker Compose stack is deployed via EC2 user-data (initial bootstrap) and updated via
SSH or SSM Session Manager after that. No Terraform involvement post-deploy.

**Exception:** The Route 53 A-record pointing to the EIP is Terraform-managed (in `environments/phase1/`).

## Deployment

Initial deploy via EC2 user-data (in `modules/ec2-monitoring-host/`):

```bash
# user-data snippet (runs on first boot)
yum install -y docker git
systemctl enable --now docker
git clone https://github.com/jcprimo/bitacora-infra /opt/bitacora-infra
cd /opt/bitacora-infra/modules/observability-stack
docker compose up -d
```

Config updates after initial deploy:

```bash
# Via SSM Session Manager (no SSH key required)
aws ssm start-session --target <instance-id> --profile primo

# On the instance
cd /opt/bitacora-infra/modules/observability-stack
git pull
docker compose up -d --force-recreate prometheus  # or whichever service changed
```
