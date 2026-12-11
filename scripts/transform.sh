#!/bin/bash

TODAY=$(date +%Y-%m-%d)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BASE_DIR="$(dirname "$SCRIPT_DIR")"
RAW_DIR="$BASE_DIR/data/raw/$TODAY"
CLEAN_DIR="$BASE_DIR/data/clean/$TODAY"
LOG_FILE="$BASE_DIR/logs/pipeline.log"

mkdir -p "$CLEAN_DIR" "$BASE_DIR/logs"

log_msg() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] [TRANSFORM] $1" | tee -a "$LOG_FILE"
}

WEATHER_RAW="$RAW_DIR/weather_raw.json"
WEATHER_CSV="$CLEAN_DIR/surabaya_weather_clean.csv"
SUMMARY_TXT="$CLEAN_DIR/weather_summary.txt"

if [ ! -f "$WEATHER_RAW" ]; then
    log_msg "ERROR: Raw weather file not found at $WEATHER_RAW. Run ingest.sh first."
    exit 1
fi

# 1. Data Cleaning: JSON -> CSV bersih
echo "timestamp,temperature_c,humidity_pct,wind_speed_kmh" > "$WEATHER_CSV"
jq -r '
  .hourly as $h |
  range(0; ($h.time | length)) as $i |
  [$h.time[$i], $h.temperature_2m[$i], $h.relative_humidity_2m[$i], $h.wind_speed_10m[$i]] |
  @csv
' "$WEATHER_RAW" | tr -d '"' >> "$WEATHER_CSV"

log_msg "Generated clean weather CSV at $WEATHER_CSV"

# 2. Ringkasan Statistik Sederhana
awk -F',' '
NR > 1 {
    temp = $2 + 0
    sum += temp
    count++
    if (count == 1 || temp < min) min = temp
    if (count == 1 || temp > max) max = temp
}
END {
    if (count > 0) {
        printf "=== Surabaya Weather Statistical Summary ===\n"
        printf "Total Hourly Records : %d\n", count
        printf "Minimum Temperature  : %.2f C\n", min
        printf "Maximum Temperature  : %.2f C\n", max
        printf "Mean Temperature     : %.2f C\n", sum / count
    } else {
        print "No valid weather records found."
    }
}' "$WEATHER_CSV" > "$SUMMARY_TXT"

log_msg "Generated statistical summary at $SUMMARY_TXT"

# 3. Data Cleaning: Apache Log -> CSV bersih
APACHE_RAW="$RAW_DIR/apache_access.log"
APACHE_CSV="$CLEAN_DIR/apache_traffic_clean.csv"

if [ -f "$APACHE_RAW" ]; then
    echo "ip_address,timestamp,method,endpoint,status_code" > "$APACHE_CSV"
    awk '{
        ip = $1
        ts = $4 " " $5
        gsub(/[\[\]]/, "", ts)
        method = $6
        gsub(/"/, "", method)
        endpoint = $7
        status = $9
        if (ip != "" && status ~ /^[0-9]+$/) {
            print ip "," ts "," method "," endpoint "," status
        }
    }' "$APACHE_RAW" >> "$APACHE_CSV"
    log_msg "Generated clean Apache traffic CSV at $APACHE_CSV"
fi
