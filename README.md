# home-server-backup

[![check](https://github.com/SilentServ/home-server-backup/actions/workflows/check.yml/badge.svg)](https://github.com/SilentServ/home-server-backup/actions/workflows/check.yml)

Two small Bash scripts for a home server: one makes a nightly backup and copies it to another computer, the other tells you whether that backup is recent and actually opens.

No accounts, no agents, nothing to install beyond `tar` and `rsync`. Read them before you run them; they're short on purpose.

## What `backup.sh` does

- Packs one folder (your Docker apps, settings, documents) into a single `.tar.gz`
- Writes it under a temporary name first, so a half-finished backup never looks complete
- Keeps 14 days on the server and deletes older ones
- Copies the backups to a second computer with `rsync` over SSH
- Optionally stops your Docker Compose apps while it copies, so databases aren't caught mid-write, and starts them again even if something fails

## What `check-backup.sh` does

You don't have a backup until you've opened one. This checks the newest file:

- is it from the last 26 hours?
- is it a sensible size?
- does the archive read from start to finish?
- with `--restore`, unpacks it into a temporary folder so you can see what's inside, then cleans up

It exits `0` when all is well and `1` when something needs attention, so you can hook it to an email, a push notification or an uptime monitor.

```
$ bash check-backup.sh /home/you/backups
Newest backup: backup-2026-12-17_0300.tar.gz, 9 hours old, 1.3G
It opens: 48211 files and folders inside.
OK
```

## Set up

1. Copy both scripts to your server.
2. Edit the settings at the top of `backup.sh`: `SOURCE`, `BACKUPS` and `OTHER`. Set `STOP_DOCKER=yes` if you run databases in Docker.
3. Make sure the server can reach the other computer over SSH with a key (not a password), and that the other computer has `rsync`.
4. Run it once by hand: `bash backup.sh`, then `bash check-backup.sh /home/you/backups --restore`.
5. Schedule both with `crontab -e`:

```
0 3 * * * bash /home/you/backup.sh >> /home/you/backup.log 2>&1
30 3 * * * bash /home/you/check-backup.sh /home/you/backups >> /home/you/backup.log 2>&1
```

If it says "permission denied" on some files, they belong to another user, which is common with Docker. Run it as root, and give root its own SSH key.

## Good to know

- **Keep one copy in another building.** Two computers in the same house can be lost to the same fire or burglary.
- **Backups are private.** They can hold passwords and keys. Only put them on drives you trust, and encrypt any copy that leaves the house.
- **Large media** (movies, music) usually doesn't belong in a nightly archive. Back up what you can't replace first.

The full walkthrough, with the reasoning behind each step, is at **[silentserv.com/guides/backups](https://silentserv.com/guides/backups)**.

## Who made this

[SilentServ](https://silentserv.com) uses this routine on its own server. If you'd rather someone else watched your backups, or kept a tested copy offsite, we're [opening that soon](https://silentserv.com/offsite-backups). The scripts stay free either way.

Issues and pull requests welcome. MIT licence.
