# vicLab: notes for AI agents

Homelab and portfolio project: single-node Talos Linux v1.14 on an HP Pavilion laptop, Kubernetes, GitOps with Argo CD.
Public repo. The owner must be able to explain every change line by line in an interview.

## Layout
- `talos/`: Image Factory schematic, machine config patches (Talos 1.14 multi-document format), `secrets.sops.yaml` (encrypted), `gen-config.sh`
- `bootstrap/install.sh`: one-time Argo CD install, then hands over to `apps/root.yaml`
- `apps/`: Argo CD Applications (app of apps), one file per app
- `manifests/<app>/`: Kustomize folders referenced from `apps/`
- `docs/adr/`: architecture decisions

## How changes reach the cluster
Branch, then PR, then the owner reviews and merges, then Argo CD syncs `main`. Nothing is applied to the cluster by hand.

## Rules
- Work on a branch and open a PR. Never push to `main`, never merge.
- Never read, decrypt or print secrets: no `sops`, nothing in `~/viclab-gen`, no kubeconfigs or `.env` files.
- Pin every version (Helm charts, images, Kustomize refs). Never `latest`.
- Prefer the simplest working solution. Comment every non-obvious line.
- Before opening a PR, render what you changed (`kubectl kustomize manifests/<app>`) and state what you verified.
- Your cluster access is read-only (Kubernetes `view` role, Talos `os:reader`). If something needs a write, say so and leave it to the owner.

## Useful read-only commands
- `kubectl -n argocd get applications`
- `kubectl get pods -A`, `kubectl describe ...`, `kubectl logs ...`
- `talosctl get <resource>`, `talosctl dmesg`
