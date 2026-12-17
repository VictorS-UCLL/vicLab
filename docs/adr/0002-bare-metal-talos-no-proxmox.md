# ADR 0002: Bare-metal Talos, Proxmox removed

- Status: Accepted
- Date: 2026-12-17
- Amends: ADR 0001 (Talos remains the OS; only the hosting model changes)

## Context
The cluster runs on a single HP Pavilion laptop (i7-9750H, 16 GB RAM, GTX 1650 Mobile).
Under Proxmox, the GPU could not be passed through to the Talos VM, so it was unusable for workloads.
Proxmox hosted one VM, cost ~2 GB RAM, and added a management layer with no isolation benefit.

## Decision
Install Talos directly on the Pavilion as a single control-plane node that also runs workloads.
GPU drivers come from Image Factory system extensions (NVIDIA open kernel modules, LTS track).
The Legion and desktop PC stay on Windows and are not cluster nodes; their GPUs are reached over Tailscale as external inference endpoints.

## Consequences
+ GPU available to pods; full 16 GB RAM for Kubernetes; one less layer to patch and secure.
+ Recovery = reinstall from Git (schematic + patches + SOPS secrets), not VM snapshots.
- No VM snapshots or hypervisor console; physical access needed if networking config breaks.
- Single node: no HA. Accepted. HA on one physical host does not protect against the host failing.
- Proxmox would be reconsidered with multiple physical machines.
