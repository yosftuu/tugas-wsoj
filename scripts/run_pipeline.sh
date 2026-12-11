#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

"$SCRIPT_DIR/ingest.sh"
"$SCRIPT_DIR/transform.sh"
"$SCRIPT_DIR/03_backup_monitor.sh"
"$SCRIPT_DIR/04_generate_web.sh"
