# Runbooks

## Availability/latency burn alert
Confirm scope and timestamp; inspect error-ratio and latency histograms, scrape target health and request counts. Check rollout status, recent Git changes, logs in Loki by pod and namespace. Identify 5xx vs slow requests. If canary failing, abort (kubectl argo rollouts abort gitops-demo -n demo), restore last known-good digest in Git and reconcile; do not fight GitOps with manual patching. Confirm SLI recovery over both alert windows, record customer impact and notify incident lead.

## Missing metrics
Check ServiceMonitor namespace/labels and endpoints, Prometheus target discovery, pod readiness and scrape logs. Probe /metrics from inside a permitted namespace. Confirm no-traffic vs missing telemetry; never treat absent data as zero errors.

## Terraform state issues
Stop overlapping applies, check backend key/prefix and role identity, compare current state with real resources using read-only plan. Back up state before any intervention. Never force-unlock without verifying the original operation is dead. Imported addresses must match module paths. Do not destroy state to fix drift.

## OIDC failure
Inspect environment name, repository subject, audience, role permissions and workflow event. AWS: check trust matches repo/environment and provider audience. GCP: check provider condition, pool principalSet member, service-account role. Never replace federation with static long-lived credentials.

## Pod failure / chaos
Verify active dev context, >=3 Ready pods, no ongoing incident and rollout healthy. Run one pod deletion only, track replacement time and user request success. Abort if readiness degrades or error budget burns. Preserve evidence; no live exercise performed automatically.

## Teardown
Verify correct account, region, cluster and state. Delete externally created services/storage and registry images, review destroy plan, confirm scope. Retain encrypted remote state and check cloud billing afterward.
