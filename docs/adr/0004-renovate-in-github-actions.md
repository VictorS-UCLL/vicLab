# ADR 0004: Renovate for updates, in my own GitHub Actions

- Status: Accepted
- Date: 2026-12-26

## Context
Everything here is pinned, so nothing changes by itself, but nothing told me about new versions either.
Argo CD ran for weeks with known security problems, two of them critical, until I happened to check.

## Decision
Renovate looks for new versions every morning and opens pull requests. I review and merge them.
It runs as a workflow in this repo, with the key that GitHub makes for every run and that expires after it.

## Consequences
+ One tool for Helm charts, images, Kustomize refs, my own programs, Talos and Kubernetes.
+ Nobody outside gets write access. Who can write to this repo can change the cluster.
- GitHub doesn't start the checks on a robot's pull request until I click "Approve workflows".
- That key may not change workflow files, so Dependabot updates the actions in there.
- For Talos and Kubernetes, merging is only half of the work (README, "Updates").

## Rejected alternatives
- Renovate's own GitHub app: easier, but a company would always have write access to this repo.
- Only Dependabot, like in my website's repo: it doesn't read Argo CD Applications, and those were the problem.
- Merging small updates automatically: not before there is monitoring that notices when one breaks something.
