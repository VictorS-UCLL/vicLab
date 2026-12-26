#!/usr/bin/env bash
# One-command bootstrap:  ./bootstrap/install.sh
# Needs: kubectl + helm + sops, the age key, KUBECONFIG pointing at the vicLab cluster. Safe to re-run.
# The repo is public, so Argo CD needs no credentials to read it.
set -euo pipefail
cd "$(dirname "$0")/.."

ARGOCD_CHART_VERSION="10.20.14"   # MUST match targetRevision in apps/argocd.yaml

echo "Target cluster: $(kubectl config current-context)"
read -rp "Bootstrap this cluster? [y/N] " ok
[[ "$ok" == "y" ]] || exit 1

# 1. Argo CD. Same chart, version and release name as apps/argocd.yaml, so Argo CD adopts itself.
helm repo add argo https://argoproj.github.io/argo-helm >/dev/null 2>&1 || true
helm repo update argo >/dev/null
helm upgrade --install argocd argo/argo-cd \
  --version "$ARGOCD_CHART_VERSION" \
  --namespace argocd --create-namespace --wait

# 2. The key of the Cloudflare Tunnel. It is encrypted in Git and Argo CD can't decrypt it (docs/adr/0003).
#    A Secret needs its namespace first. Argo CD takes that over in the next step.
kubectl apply -f manifests/cloudflared/namespace.yaml
sops decrypt manifests/cloudflared/credentials.sops.yaml | kubectl apply -f -

# 3. Hand over to Git. From here on, everything comes from apps/ on main.
kubectl apply -f apps/root.yaml

echo
echo "Done. Watch the sync:  kubectl -n argocd get applications -w"
echo "Argo CD UI:            kubectl -n argocd port-forward svc/argocd-server 8080:443"
echo "Admin password:        kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d"
