# vicLab

*one laptop · one node · everything from git*

![Talos](https://img.shields.io/badge/OS-Talos%20Linux-ff7300?style=flat-square)
![Kubernetes](https://img.shields.io/badge/Kubernetes-bare%20metal-326ce5?style=flat-square&logo=kubernetes&logoColor=white)
![Argo CD](https://img.shields.io/badge/GitOps-Argo%20CD-ef7b4d?style=flat-square&logo=argo&logoColor=white)
![GPU](https://img.shields.io/badge/GPU-GTX%201650-76b900?style=flat-square&logo=nvidia&logoColor=white)
![Nodes](https://img.shields.io/badge/nodes-1-lightgrey?style=flat-square)

My homelab: an old HP Pavilion gaming laptop running Kubernetes on bare-metal Talos Linux,
managed entirely from this repo with Argo CD.

**If it's not in git, it doesn't exist.** The laptop holds no hand-made state. If it dies,
I reinstall Talos from the files in `talos/`, run one script, and Argo CD rebuilds the rest from `main`.

---

## How it fits together

```mermaid
flowchart LR
    subgraph pavilion[HP Pavilion · bare metal]
        talos[Talos Linux<br/>no SSH, API only] --> k8s[Kubernetes]
        argo[Argo CD] -->|applies apps/ + manifests/| k8s
        k8s --> pods[storage · GPU plugin · apps]
        tunnel[cloudflared] --> site[my website]
    end

    visitor([visitor]) -->|vic-lab.dev| cf[Cloudflare]
    tunnel <-->|opened from the inside| cf

    me([me]) -->|branch, PR, merge| repo[(GitHub<br/>vicLab · main)]
    me -->|talosctl<br/>talos/ config| talos
    repo -->|pulled by| argo
    claude([Claude Code]) -.->|read-only| k8s
```

Two ways in, on purpose:

- **The OS layer is pushed.** I apply `talos/` with `talosctl`. Argo CD runs *inside* the cluster,
  so it can't manage the machine underneath itself.
- **Everything else is pulled.** Argo CD watches `apps/` on `main`. A new service is one new
  file and a merged PR. Manual changes in the cluster get reverted.

## The box

| | |
|---|---|
| Machine | HP Pavilion 15 gaming laptop (2019) |
| CPU / RAM | Intel i7-9750H (6 cores / 12 threads), 16 GB |
| GPU | NVIDIA GTX 1650 Mobile, 4 GB, available to pods as `nvidia.com/gpu` |
| Disk | 512 GB NVMe: 100 GiB for Talos, ~400 GB for persistent volumes |
| Network | Wired gigabit, static IP |
| OS | Talos Linux, single node: control plane and workloads |

No high availability, and that's deliberate. Three nodes on one laptop would share one disk,
one power supply and one network card. Fast, boring rebuilds from git beat fake redundancy.

## What runs on it

| App | What it does |
|---|---|
| Argo CD | Syncs the cluster with `apps/` on `main`. Manages itself too. |
| local-path-provisioner | Default StorageClass. Volumes live on a dedicated Talos user volume, so a Talos reset doesn't wipe them. Data stays on the disk when an app is removed. |
| NVIDIA device plugin + RuntimeClass | Lets pods ask for the GPU. Driver: NVIDIA open kernel modules (580 LTS) as a Talos extension. |
| vic-cv-site | [My website](https://vic-lab.dev), built in [its own repo](https://github.com/VictorS-UCLL/vic-cv-site). |
| cloudflared | The way in for visitors: a Cloudflare Tunnel, so my home network has no open port. |
| syncthing | Always-on copy of my notes and school files, so my PC and laptop don't have to be on at the same time. At home or over Tailscale, never over the open internet. |
| claude-access | Read-only identity for AI tooling: can look, can't change anything, can't read Secrets. |

## Roadmap

- [x] **Bare-metal Talos.** Proxmox removed, GPU working in pods ([ADR 0002](docs/adr/0002-bare-metal-talos-no-proxmox.md))
- [x] **GitOps.** One-command bootstrap, app of apps, Argo CD managing itself
- [x] **Read-only access for AI agents.** Claude Code can inspect the cluster, changes go through PRs
- [x] **My website, online.** Through a Cloudflare Tunnel, so nothing needs an open port ([ADR 0003](docs/adr/0003-cloudflare-tunnel-config-in-git.md))
- [x] **Network policies.** The website and the tunnel can only reach what they need
- [x] **Automatic updates.** Renovate opens a PR for every new version, also of my website
- [x] **Admin access over Tailscale.** From anywhere, but never over the open internet ([ADR 0005](docs/adr/0005-tailscale-in-talos.md))
- [ ] **Monitoring.** kube-prometheus-stack
- [ ] **Syncthing,** as the always-on sync hub for my notes
- [ ] **Local LLMs.** Ollama on the GTX 1650, with my desktop's RTX 4080 as the main endpoint over Tailscale
- [ ] **Backups and a real DR drill.** Wipe it, rebuild it from git, time it
- [ ] **Envoy Gateway (Gateway API).** Once there are enough apps to need real routing

Details live in the [issues](https://github.com/VictorS-UCLL/vicLab/issues).

## Rebuild from zero

Every CLI version is pinned in `mise.toml`.

```bash
mise install

# 1. Installer image: the schematic lists the extensions (NVIDIA driver, Intel microcode, Realtek firmware, Tailscale)
curl -X POST --data-binary @talos/schematic.yaml https://factory.talos.dev/schematics
#    download https://factory.talos.dev/image/<schematic-id>/<version in talos/patches/install.yaml>/metal-amd64.iso
#    and write it to a USB stick (Rufus: DD mode). Boot the laptop from it.

# 2. Machine config: decrypts the secrets and renders it outside the repo (~/viclab-gen/generated)
./talos/gen-config.sh

# 3. Install Talos (wipes the disk) and start Kubernetes
talosctl apply-config --insecure -n <ip-shown-on-screen> --file ~/viclab-gen/generated/controlplane.yaml
cp ~/viclab-gen/generated/talosconfig ~/viclab-gen/talosconfig
export TALOSCONFIG=~/viclab-gen/talosconfig
talosctl config endpoint 192.168.0.50 && talosctl config node 192.168.0.50
talosctl bootstrap                        # once, ever
talosctl kubeconfig ~/viclab-gen/kubeconfig && export KUBECONFIG=~/viclab-gen/kubeconfig
rm -rf ~/viclab-gen/generated             # plaintext secrets: keep only talosconfig + kubeconfig

# 4. Hand over to git. Also puts the key of the Cloudflare Tunnel in the cluster
./bootstrap/install.sh

# 5. Log in to Tailscale: open the link from this log in a private window and sign in with GitHub. Then remove
#    the old device and turn off key expiry for the new one on https://login.tailscale.com/admin/machines
talosctl logs ext-tailscale | grep login.tailscale.com

# 6. From now on, use the name instead of the IP address, so it works at home and everywhere else
talosctl config endpoint talos-cp-01
kubectl config set-cluster viclab --server=https://talos-cp-01:6443
```

After step 4, Argo CD installs everything in `apps/`. The GPU comes back on its own: the node label
it needs is part of the Talos config, not a manual `kubectl label`.

## Updates

Every version is pinned, and Renovate opens a pull request when there is a newer one: once a week for most things,
every morning for my website ([`renovate.json5`](.github/renovate.json5)). I read it and merge it, and Argo CD does the rest.

Argo CD can't update what it runs on, so Talos and Kubernetes need one more command after the merge.
Talos goes first, because it decides [which Kubernetes versions](https://docs.siderolabs.com/talos/v1.14/getting-started/support-matrix) work (1.14 goes up to 1.37):

```bash
git switch main && git pull && mise install   # talosctl should have the new version too
# Talos: the laptop restarts. Go to the newest 1.14 before 1.15, and never skip a minor version
talosctl -n 192.168.0.50 upgrade --image "$(grep -o 'factory.talos.dev.*' talos/patches/install.yaml)"
# Kubernetes: the version is in talos/gen-config.sh
talosctl -n 192.168.0.50 upgrade-k8s --to <version>
```

## Repo map

```
talos/
├── schematic.yaml       Image Factory: which extensions go into the installer
├── patches/             machine config, Talos 1.14 document format
├── secrets.sops.yaml    cluster identity, encrypted
└── gen-config.sh        render the machine config from the above
bootstrap/install.sh     one-time Argo CD install, then hand over to apps/root.yaml
apps/                    Argo CD Applications (app of apps), one file per app
manifests/               Kustomize folders the apps point to
docs/adr/                why things are the way they are
AGENTS.md                rules for AI agents working in this repo
.github/                 the check for readable secrets, Renovate, and the GitHub settings of this repo as code
```

## Security model

- **`main` is protected.** Every change goes through a PR, and Argo CD only ever syncs `main`.
- **Secrets are encrypted before they're committed** (SOPS + age, rules in `.sops.yaml`).
  The age key never touches the repo: it lives on my workstation and in my password manager.
  A check on every PR fails if something readable slipped in.
- **Admin credentials stay off the repo.** The talosconfig and kubeconfig live only on my workstation.
  Rendered machine configs contain plaintext secrets, so they're written outside the repo and deleted after use.
- **One way in.** The only public addresses are the ones in `manifests/cloudflared/config.yaml`.
  Everything else gets a 404, and the tunnel is opened from the inside.
- **Admin access goes over Tailscale,** my own private network. My devices can reach the laptop, but nothing on the
  laptop can use it to reach my devices. Talos and Kubernetes still ask for their own certificates.
- **Apps on the internet are locked in.** Network policies let the website answer visitors and nothing else.
  It can't reach Argo CD, the Kubernetes API, my home network or the internet.
- **Everything is pinned.** Helm charts, Kustomize refs, the Talos version and its extensions. No `latest`.
- **Privilege is the exception.** Talos enforces the `baseline` pod security level. Only the two
  namespaces that need host access (local storage, GPU plugin) are labelled `privileged`.
- **AI tooling is read-only.** A dedicated ServiceAccount bound to `view` (no Secrets), a Talos
  `os:reader` client certificate, and allow/ask/deny rules in `.claude/settings.json`.

## Things that bit me

- **After a Talos update, no app started again.** `talosctl upgrade` closes the node for new pods before the restart.
  It should open it again, but it kept "retrying" while the laptop was already back. `kubectl uncordon talos-cp-01` fixed it.
- **Tailscale joined the wrong network.** The browser was still logged in with another account, and after that
  Tailscale held on to that login. Talos has no shell to log out with, so it got a new, empty folder (`TS_STATE_DIR`).
- **Talos 1.14 split the machine config into separate documents.** Patches written for the old
  all-in-one format conflicted with the new `ResolverConfig`, `HostnameConfig` and `KubeNodeConfig`.
  `talosctl validate` caught it before anything was installed.
- **The NVIDIA device plugin scheduled zero pods.** Its chart only runs on nodes labelled as having
  an NVIDIA GPU, a label normally set by Node Feature Discovery. Fixed with a label in the Talos config.
- **Cloudflare's 1.1.1.1 stops answering Belgian IPs in January 2027** (a court order about piracy
  blocking). The node uses my ISP's resolver plus Google instead.
- **`local-path` deletes the data when the volume claim is deleted.** Combined with Argo CD pruning,
  removing a claim from git would delete its data. Kubernetes doesn't let you change that on an existing StorageClass,
  so there is a new one that keeps the data, `local-path-retain` ([ADR 0006](docs/adr/0006-keep-and-back-up-app-data.md)).

## History

v1 was K3s on Ubuntu VMs under Proxmox, set up by hand over SSH. It worked, but too much of it lived
only on the server, and the GPU was never usable. This repo is the rebuild: the git history and
[the ADRs](docs/adr/) tell the story of how it got here.

---

Working on this repo with an AI agent? Start with [AGENTS.md](AGENTS.md).
