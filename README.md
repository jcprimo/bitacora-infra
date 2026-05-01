# Bitácora Infrastructure

Infrastructure as code for the Bitácora platform.

## What lives here

- **Terraform** — AWS provisioning (Phase 1: observability stack on EC2 t2.micro)
- **Observability config-as-code** — Prometheus rules, Alertmanager config, Grafana dashboards
- **Docker Compose** — local LGTM-lite stack for development

## Phase 1 scope

LGTM-lite observability stack (Grafana + Loki + Prometheus) on AWS Free Tier,
instrumenting the Bitácora VPS (`dashboard.bitacora.cloud`) with SLOs, multi-burn-rate
alerts, and a dead man's switch watchdog.

See `docs/briefs/aws-phase1-terraform-plan.md` in `primo-engineering-team` for design rationale.

## Agent routing

Infra tickets (`[INFRA]` prefix, `AWS-*`) dispatch to `asmodeus`.
Dashboard instrumentation tickets dispatch to `baal`.
