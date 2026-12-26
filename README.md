# Multi-cloud GitOps & SRE platform

[![Validation](https://github.com/gsatishkumar0066/multi-cloud-gitops-sre-platform/actions/workflows/ci.yml/badge.svg)](https://github.com/gsatishkumar0066/multi-cloud-gitops-sre-platform/actions/workflows/ci.yml)

Independent engineering portfolio by G. Satish Kumar, designed as an end-to-end reference lab, not a claim of employer infrastructure or a running production system.

**Safety:** No cloud resources are created by the default CI workflow. Cloud workflows are disabled unless the repository variable `CLOUD_ENABLED` is explicitly set. IAM, state, registries, cluster credentials, GitHub Environment reviews, and costs must be reviewed before deployment. Images use a deliberately invalid registry until an operator supplies a scanned immutable digest.

## Architecture

```mermaid
flowchart LR
  PR[Pull request] --> CI[Tests / Docker / Trivy / Checkov]
  PR --> Plan[Opt-in Terraform plan via OIDC]
  Main[Reviewed main merge] --> Apply[Opt-in approved Terraform apply]
  Apply --> AWS[AWS VPC / EKS / IAM / ECR]
  Apply --> GCP[GCP VPC / GKE / Artifact Registry]
  State[(Protected remote state)] --- Apply
  CI --> Image[Opt-in scanned image publishing]
  Image --> Review[Reviewed GitOps digest change]
  Review --> Argo[Argo CD App-of-Apps per cluster]
  Argo --> Roll[Argo Rollouts canary]
  Roll --> AWS
  Roll --> GCP
  AWS --> Obs[Prometheus / Grafana / Loki / Alloy]
  GCP --> Obs
  Obs --> Roll
  Obs --> Alerts[Slack / PagerDuty]
```

## Repository guide

| Phase | Path | Purpose |
|---|---|---|
| 1 | [app](app/) | Python HTTP service, probes, Prometheus metrics, multi-stage non-root Docker image |
| 2 | [infra](infra/) | AWS/GCP network, clusters, IAM/registries and remote-state bootstraps; dev/prod roots |
| 3 | [.github/workflows](.github/workflows/) | Unprivileged CI, opt-in keyless cloud plan/apply and scanned image publication |
| 4 | [gitops](gitops/) | App-of-Apps, per-cluster overlays, canary analysis |
| 5 | [gitops/observability](gitops/observability/) | Prometheus, Grafana, Loki, Alloy and Slack/PagerDuty configuration |
| 6 | [scripts](scripts/) / [docs](docs/) | Guarded chaos, teardown, runbooks and postmortems |

## Run locally (no cloud account)

```bash
python -m unittest discover -s app/tests -v
python -m app.server
# From another shell
curl -fsS localhost:8080/healthz
curl -fsS localhost:8080/readyz
curl -fsS localhost:8080/
curl -fsS localhost:8080/metrics
# Optional: pip install pyyaml==6.0.2
python scripts/validate.py
docker build -f app/Dockerfile -t gitops-demo:local .
docker run --rm -p 127.0.0.1:8080:8080 gitops-demo:local
```

![Recorded local service demo](docs/demo.gif)

The GIF records local HTTP endpoint responses and metric output, not real cloud deployment or chaos results.

## SRE objectives (30-day rolling window)

- Availability: at least 99.9% of application requests are non-5xx; probes and scrapes excluded.
- Latency: at least 95% of requests finish within 300 ms; dashboard also displays p95. A low-volume/no-traffic interval is not evidence of compliance.
- Error-budget burn: 14.4x across 1h and 5m; 6x across 6h and 30m, independently for each SLI.
- Canary: 25% then 50% then 100% replica-weight progression. Up to 1 surge replica; require availability, latency and minimum traffic checks. Failed analysis aborts the rollout; reconcile the Git digest with the stable version. Replica weighting is approximate, not service-mesh traffic splitting.

## Deployment and evidence

Read [setup](docs/setup.md), [runbooks](docs/runbooks.md), and [postmortem template](docs/postmortem.md). Live cloud plan/apply, Helm installation, real canary/chaos exercise, and alert delivery require explicit operator approval and configuration; none are represented as having already happened. The included Checkov job is report-only: findings must be triaged before enabling cloud. Default CI builds and scans the container and validates Terraform and manifest structure; consult Actions for observed results.
