# ADR 0006: Keep app data, and back it up to Cloudflare R2

- Status: Accepted. The first half is built, the backup comes together with Syncthing
- Date: 2026-12-26

## Context
Git can rebuild every app, but not the data inside it. No app keeps data yet. Syncthing will be the first one.
Two things can go wrong: the cluster deletes the data by itself, or the laptop is broken, stolen or wiped.
Syncthing is not a backup, because it also copies mistakes and deletions to my other devices.

## Decision
**1. The cluster never deletes data by itself.**
- The default StorageClass is now `local-path-retain`. When a volume claim is deleted, the folder stays on the disk.
- Claims with real data also get `argocd.argoproj.io/sync-options: Prune=false,Delete=false`, so Argo CD leaves them alone.

**2. Every night, restic makes an encrypted backup to Cloudflare R2.**
- restic encrypts on the laptop. Cloudflare only stores files it can't read.
- Only data that Git can't rebuild goes in, so my notes and not Grafana's numbers.
- The key on the cluster works for this one bucket only, and can't change the settings of the bucket.
- That key could still delete files, so a bucket lock without an end date protects everything except restic's own `locks/`
  folder. A lock of, say, 90 days is not enough: new backups keep using old files, and those would lose their protection.
- I also keep the password of restic outside the laptop. Without it, the backup is useless.

## Consequences
+ A mistake in Git, a broken disk or a stolen laptop doesn't cost me my notes.
+ Someone who breaks into the cluster can't delete the old backups.
- Data of a removed app stays on the disk until I delete it. To use it again, I have to make a new volume by hand that points to it.
- Old backups are never cleaned up automatically, because the lock blocks that too. My notes are far below the free 10 GB,
  so that is fine. If it ever gets too big, I take the lock off and clean up from my PC.
- My website's tunnel and my backups are both in one Cloudflare account.
- A backup that silently stops is as bad as none, so it needs an alert once there is monitoring.

## Rejected alternatives
- Changing the existing `local-path` class: Kubernetes doesn't allow a new `reclaimPolicy` on a class that already exists.
- Only a backup to my PC: it's in the same house, and it has to be on.
- Backblaze B2: it can hide deleted files for 30 days first, so old backups could be cleaned up safely and automatically.
  But it's one more account, for a problem I don't have with this little data.
- Velero: also backs up what is in Kubernetes, but Git already has that.
