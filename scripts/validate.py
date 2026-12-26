"""Offline contract tests; never contacts a Kubernetes cluster or cloud."""
import json
from pathlib import Path
import yaml
ROOT=Path(__file__).resolve().parents[1]
def docs(path):
    return list(yaml.safe_load_all(path.read_text()))
for path in ROOT.glob("gitops/**/*.yaml"):
    for d in docs(path):
        assert isinstance(d, dict) and "kind" in d, path
for path in ROOT.glob(".github/workflows/*.yml"):
    assert docs(path)[0]["jobs"], path
for cloud in ("aws","gcp"):
    for env in ("dev","prod"):
        p=ROOT/"infra/environments"/cloud/env
        assert all((p/f).exists() for f in ("main.tf","backend.hcl.example","terraform.tfvars.example"))
        k=docs(ROOT/f"gitops/overlays/{cloud}-{env}/kustomization.yaml")[0]
        assert k["images"][0]["newName"] == "registry.invalid/gitops-demo"
rollout=docs(ROOT/"gitops/base/rollout.yaml")[0]
assert len(rollout["spec"]["strategy"]["canary"]["steps"]) == 7
slo=docs(ROOT/"gitops/base/slo.yaml")[0]
assert len(slo["spec"]["groups"][0]["rules"]) == 13
dashboard=docs(ROOT/"gitops/observability/dashboard.yaml")[0]
assert len(json.loads(dashboard["data"]["gitops-slo.json"])["panels"]) == 4
for f in ("cloud.yml","publish-image.yml"):
    assert "vars.CLOUD_ENABLED == 'true'" in (ROOT/".github/workflows"/f).read_text()
assert "ALLOW_DESTROY" in (ROOT/"scripts/teardown.sh").read_text()
print("Offline manifest, dashboard, safety-gate and structure tests passed")
