# EC2 SQLite Backup and Restore Runbook

This runbook documents how to create a full production database backup from EC2, download it locally, and restore it later.

## Scope

This backup captures everything under `/opt/speypos/db`, which is mounted to `/rails/storage` in the app container.

Expected files include:

- `production.sqlite3` (primary DB)
- `production.sqlite3-wal` and `production.sqlite3-shm` (if present)
- `production_cache.sqlite3`
- `production_queue.sqlite3`
- `production_cable.sqlite3` (if present)

## 1) Create a Full Backup on EC2

SSH into EC2:

```bash
ssh ec2-user@YOUR_EC2_HOST
```

Stop the running app container for a fully consistent snapshot:

```bash
docker stop speypos-cloud
```

Create a timestamped archive:

```bash
TS=$(date +%F-%H%M%S)
sudo mkdir -p /opt/speypos/backups
sudo tar -czf /opt/speypos/backups/speypos-db-$TS.tar.gz -C /opt/speypos/db .
sudo ls -lh /opt/speypos/backups/speypos-db-$TS.tar.gz
sudo sha256sum /opt/speypos/backups/speypos-db-$TS.tar.gz
```

Start the app container again:

```bash
docker start speypos-cloud
```

## 2) Download Backup to Local Machine

Run this on your local machine:

```bash
scp ec2-user@YOUR_EC2_HOST:/opt/speypos/backups/speypos-db-YYYY-MM-DD-HHMMSS.tar.gz .
```

Replace the timestamp in the filename with the actual value generated on EC2.

## 3) Verify Backup Integrity

On local machine:

```bash
shasum -a 256 speypos-db-YYYY-MM-DD-HHMMSS.tar.gz
tar -tzf speypos-db-YYYY-MM-DD-HHMMSS.tar.gz
```

Compare SHA256 output with EC2 `sha256sum` output and confirm expected DB files are present.

## 4) Restore Backup to EC2

Upload archive back to EC2 (if not already there):

```bash
scp speypos-db-YYYY-MM-DD-HHMMSS.tar.gz ec2-user@YOUR_EC2_HOST:/tmp/
```

SSH into EC2 and stop app:

```bash
ssh ec2-user@YOUR_EC2_HOST
docker stop speypos-cloud
```

Create a safety backup of current server state before restore:

```bash
TS=$(date +%F-%H%M%S)
sudo mkdir -p /opt/speypos/db-pre-restore-$TS
sudo cp -a /opt/speypos/db/. /opt/speypos/db-pre-restore-$TS/
```

Extract backup into live DB path:

```bash
sudo tar -xzf /tmp/speypos-db-YYYY-MM-DD-HHMMSS.tar.gz -C /opt/speypos/db
```

Fix ownership and permissions for container user `1000:1000`:

```bash
sudo chown -R 1000:1000 /opt/speypos/db
sudo find /opt/speypos/db -type f -name '*.sqlite3*' -exec chmod 640 {} \;
```

Start app and verify:

```bash
docker start speypos-cloud
docker logs --tail 200 speypos-cloud
docker exec -it speypos-cloud ./bin/rails runner "puts Store.count"
```

## 5) Notes

- Keep WAL/SHM files with the main DB when they exist.
- If backup schema is older, run migrations after restore:

```bash
docker exec -it speypos-cloud ./bin/rails db:migrate
docker exec -it speypos-cloud ./bin/rails db:queue:prepare
```

- This process is intended for manual backup and disaster recovery.
