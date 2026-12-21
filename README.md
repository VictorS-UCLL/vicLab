# vicLab

My homelab: one old HP Pavilion laptop running Kubernetes on Talos Linux,
managed entirely from this repo with Argo CD.

The rule is simple: **if it's not in git, it doesn't exist.** If the laptop dies,
I reinstall Talos, run two scripts, and Argo CD rebuilds everything else from `main`.

## The hardware

| | |
|---|---|
| Machine | HP Pavilion laptop |
| CPU / RAM | i7-9750H, 16 GB |
| GPU | GTX 1650 Mobile, available to pods as `nvidia.com/gpu` |
| OS | Talos Linux v1.14, bare metal, single node |

One node does everything: control plane and workloads. No high availability,
and I'm fine with that. HA on one physical box doesn't protect you when the box dies.

## What runs on it

| App | What it does |
|---|---|
| Argo CD | Pulls `apps/` from this repo and keeps the cluster in sync. It also manages itself. |
| local-path-provisioner | Default StorageClass. Volumes live on a dedicated Talos user volume. |
| NVIDIA device plugin + RuntimeClass | Lets pods use the GPU. |
| claude-access | A read-only identity for AI tooling: can look, can't touch, can't see Secrets. |

## Why these choices

- **Talos instead of K3s on Ubuntu.** No SSH, no shell, nothing to drift. My last setup
  had important stuff living only on the server. Never again. [ADR 0001](docs/adr/0001-talos-instead-of-k3s.md)
- **Bare metal instead of Proxmox.** The GPU couldn't be passed through to the VM, and
  Proxmox was eating 2 GB of RAM to host a single VM. [ADR 0002](docs/adr/0002-bare-metal-talos-no-proxmox.md)
- **GitOps with Argo CD.** Changes go through a PR, never `kubectl apply` by hand.

## Repo layout

```
talos/       Image Factory schematic, machine config patches, encrypted secrets
bootstrap/   One-time Argo CD install, then hands over to apps/root.yaml
apps/        Argo CD Applications (app of apps), one file per app
manifests/   Kustomize folders the apps point to
docs/adr/    Why things are the way they are
```

## Rebuild from zero

1. Boot the Pavilion from a Talos ISO built with `talos/schematic.yaml` on [Image Factory](https://factory.talos.dev).
2. `./talos/gen-config.sh` decrypts the secrets and generates the machine config outside the repo.
3. Apply the config and bootstrap the node with `talosctl`.
4. `./bootstrap/install.sh` installs Argo CD and points it at `apps/`. Argo CD does the rest.

All CLI versions are pinned in `mise.toml`, so `mise install` gets the right tools.

## How I make changes

Branch, PR, review, merge. `main` is protected, and Argo CD only ever syncs `main`.
Every version is pinned: Helm charts, images, Kustomize refs. No `latest`.

## Secrets

Encrypted with SOPS + age before they're committed (rules in `.sops.yaml`). The only
thing that lives outside the repo is the age key, kept in my password manager.
Generated configs with plaintext secrets (machine configs, talosconfig, kubeconfig)
stay outside the repo and get deleted after use.

## What's next

- Ingress (Traefik) and a Cloudflare Tunnel, so nothing needs an open port
- Monitoring with kube-prometheus-stack
- Move my portfolio onto this cluster
- Backups for etcd and volumes ([#7](https://github.com/VictorS-UCLL/vicLab/issues/7))
- CI that blocks unencrypted secrets ([#5](https://github.com/VictorS-UCLL/vicLab/issues/5))
- A real disaster-recovery drill: wipe it, rebuild it, time it

Working with AI agents on this repo? Read [AGENTS.md](AGENTS.md) first.
