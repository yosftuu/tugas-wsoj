#!/bin/bash

TODAY=$(date +%Y-%m-%d)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BASE_DIR="$(dirname "$SCRIPT_DIR")"
RAW_DIR="$BASE_DIR/data/raw/$TODAY"
LOG_FILE="$BASE_DIR/logs/pipeline.log"

mkdir -p "$RAW_DIR" "$BASE_DIR/logs"

log_msg() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] [INGEST] $1" | tee -a "$LOG_FILE"
}

# 1. Network Check
log_msg "Checking network connectivity to Open-Meteo..."
if ! ping -c 2 -W 3 api.open-meteo.com > /dev/null 2>&1; then
    log_msg "ERROR: Network unreachable or DNS failure. Aborting ingestion."
    exit 1
fi
log_msg "Network check passed."

# 2. External Public API Ingestion (Open-Meteo Surabaya)
API_URL="https://api.open-meteo.com/v1/forecast?latitude=-7.2575&longitude=112.7521&hourly=temperature_2m,relative_humidity_2m,wind_speed_10m&timezone=Asia%2FJakarta&forecast_days=1"
WEATHER_OUT="$RAW_DIR/weather_raw.json"

if curl -fsS "$API_URL" -o "$WEATHER_OUT"; then
    log_msg "Successfully downloaded weather JSON to $WEATHER_OUT"
else
    log_msg "ERROR: Failed to fetch data from Open-Meteo API."
    exit 1
fi

# 3. Internal Web Server Access Log Ingestion
APACHE_SRC="/var/log/apache2/access.log"
APACHE_OUT="$RAW_DIR/apache_access.log"

if [ -r "$APACHE_SRC" ]; then
    cp "$APACHE_SRC" "$APACHE_OUT"
    log_msg "Copied Apache access log to $APACHE_OUT"
else
    log_msg "WARNING: $APACHE_SRC not readable. Creating placeholder log entry."
    echo "127.0.0.1 - - [$(date '+%d/%b/%Y:%H:%M:%S %z')] \"GET / HTTP/1.1\" 200 512" > "$APACHE_OUT"
fi
