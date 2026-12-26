#!/usr/bin/env bash
# Regenerate Talos machine config from Git. Output goes to ~/viclab-gen/generated (outside the repo).
set -euo pipefail
cd "$(dirname "$0")/.."
NODE_IP="${NODE_IP:-192.168.0.50}"
KUBERNETES_VERSION="1.37.4" # without this, a rebuild gets the version that talosctl likes best
OUT="$HOME/viclab-gen/generated"
mkdir -p "$OUT" && chmod 700 "$HOME/viclab-gen" "$OUT"

sops -d talos/secrets.sops.yaml > "$OUT/secrets.yaml"
chmod 600 "$OUT/secrets.yaml"

talosctl gen config viclab "https://$NODE_IP:6443" \
  --with-secrets "$OUT/secrets.yaml" \
  --kubernetes-version "$KUBERNETES_VERSION" \
  --config-patch @talos/patches/install.yaml \
  --config-patch @talos/patches/network.yaml \
  --config-patch @talos/patches/network-policies.yaml \
  --config-patch @talos/patches/dns-hostname.yaml \
  --config-patch @talos/patches/single-node.yaml \
  --config-patch @talos/patches/storage.yaml \
  --config-patch @talos/patches/nvidia.yaml \
  --config-patch @talos/patches/gpu-node.yaml \
  --config-patch @talos/patches/tailscale.yaml \
  --output-dir "$OUT" --force
chmod 600 "$OUT"/*

talosctl validate --config "$OUT/controlplane.yaml" --mode metal
echo "Generated in $OUT. Delete it when done: rm -rf $OUT"
