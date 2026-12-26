#!/usr/bin/env bash
# Fails if a *.sops.yaml file has something readable in it that should be encrypted:  bash .github/check-sops.sh
# Needs only yq. It looks at the outside, so it doesn't need my age key.
set -euo pipefail
cd "$(dirname "$0")/.."

failed=0
for file in $(git ls-files '?*.sops.y*ml'); do # not .sops.yaml itself, those are the rules
  # sops adds a "sops" part with a checksum (mac) when it encrypts a file.
  mac=$(yq '.sops.mac // ""' "$file")
  # In a Kubernetes Secret, the name and the kind stay readable (.sops.yaml). Every other value has to start with ENC[.
  readable=$(yq 'del(.sops, .apiVersion, .kind, .metadata, .type)
    | [.. | select(kind == "scalar") | select(. != null and . != "") | select(tostring | test("^ENC\[") | not)]
    | length' "$file")
  if [[ -z "$mac" || "$readable" != "0" ]]; then
    echo "NOT ENCRYPTED: $file"
    failed=1
  else
    echo "ok: $file"
  fi
done
exit "$failed"
