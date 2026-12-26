# ADR 0003: Cloudflare Tunnel, with its config in Git

- Status: Accepted
- Date: 2026-12-26

## Context
My website runs on the cluster and has to be reachable at vic-lab.dev. The laptop is in my home network,
where I don't want to open a port or publish my home IP address.
In v1, the cloudflared config only existed on the server and not in Git (ADR 0001).

## Decision
Run `cloudflared` in the cluster. It connects outwards to Cloudflare, and visitors come in through that connection.

- **The list of public addresses is a file in Git** (`manifests/cloudflared/config.yaml`), not a setting in
  Cloudflare's dashboard. Putting an app online is a pull request, like every other change.
- **The key of the tunnel is in Git too, encrypted with SOPS.** Argo CD can't decrypt SOPS, so
  `bootstrap/install.sh` puts it in the cluster. The Talos secrets work the same way: encrypted in Git, applied by me.

## Consequences
+ No open port, and visitors don't see my home IP address. Argo CD and the rest are not in the list, so they stay private.
+ Everything needed for a rebuild is in Git, except the age key.
- Cloudflare sees all traffic, because it decrypts HTTPS before it goes into the tunnel. Fine for a public website.
- If the key changes, I have to encrypt and apply it myself. Argo CD doesn't notice.
- The DNS record is made once with `cloudflared tunnel route dns`, and is not in Git.

## Rejected alternatives
- Tunnel managed in the dashboard: easier to start with, but then Git doesn't know what is public.
- A SOPS plugin for Argo CD, Sealed Secrets or External Secrets: more software to run and keep up to date,
  for one secret that almost never changes. Worth another look when there are more of them.
- Opening ports 80 and 443 on my router: shows my home IP address, and I would have to renew certificates.

## How the encrypted key was made
`cloudflared tunnel create viclab` saves the key as a file on my computer. This turns it into an encrypted Secret,
without a readable copy in the repo:

```bash
kubectl create secret generic tunnel-credentials --namespace cloudflared \
  --from-file=credentials.json=<file> --dry-run=client --output yaml \
  | sops encrypt --filename-override manifests/cloudflared/credentials.sops.yaml \
      --output manifests/cloudflared/credentials.sops.yaml
```
