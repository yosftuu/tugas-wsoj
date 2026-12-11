#!/bin/bash
set -e

BASE_DIR="$(cd "$(dirname "$0")/.." && pwd)"
LOG_FILE="$BASE_DIR/logs/pipeline.log"
BACKUP_DEST="backup_user@localhost:~/backup_pipeline/"

mkdir -p "$BASE_DIR/logs" "$BASE_DIR/data/clean"

echo "[$(date '+%Y-%m-%d %H:%M:%S')] === TAHAP 3: MONITORING & BACKUP ===" | tee -a "$LOG_FILE"

# 1. Catat penggunaan resource CPU & RAM (top & ps)
{
    echo "--- Resource Snapshot $(date '+%Y-%m-%d %H:%M:%S') ---"
    top -b -n 1 | head -n 5
    ps -eo pid,user,pcpu,pmem,comm --sort=-pcpu | head -n 6
} >> "$BASE_DIR/logs/resource.log"

# 2. Backup data bersih via rsync over SSH
rsync -avz -e "ssh -i /home/pipeline_user/.ssh/id_ed25519 -o StrictHostKeyChecking=no" \
    "$BASE_DIR/data/clean/" "$BACKUP_DEST" >> "$LOG_FILE" 2>&1

echo "[OK] Monitoring & backup rsync ke $BACKUP_DEST selesai." | tee -a "$LOG_FILE"
