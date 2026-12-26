# ADR 0005: Admin access over Tailscale, in Talos itself

- Status: Accepted
- Date: 2026-12-26

## Context
Argo CD and the APIs of Talos and Kubernetes can only be reached from my home network. That is safe,
but when something breaks while I'm away, I can't look at it.

## Decision
Run Tailscale as an extension of Talos, so the laptop is in the same private network as my PC and my other laptop.

- **In Talos, not in Kubernetes:** I need it most when Kubernetes is broken.
- **One direction:** it runs in "userspace" mode. My devices can reach vicLab, but the apps on vicLab
  can't use it to reach my devices.
- **No key in Git:** without a key, Tailscale prints a login link in its log. I open it once.
  A key would be one more secret, and it expires within 90 days anyway.

## Consequences
+ My normal logins for Talos and Kubernetes work from anywhere, and still protect both.
+ No open port, and nothing extra on the internet.
- Who gets into my Tailscale account (GitHub, with two-factor login) can knock on every port of the laptop.
- After a rebuild I have to log it in again and remove the old device.
- Argo CD still needs a `port-forward`.

## Rejected alternatives
- Tailscale's operator in Kubernetes: gives every app its own private address, but doesn't work when Kubernetes doesn't.
- Admin pages behind Cloudflare with a login: then they would be on the internet after all.
