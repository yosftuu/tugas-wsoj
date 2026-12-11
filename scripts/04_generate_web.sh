#!/bin/bash
set -e

BASE_DIR="$(cd "$(dirname "$0")/.." && pwd)"
TODAY=$(date +%Y-%m-%d)
CLEAN_DIR="$BASE_DIR/data/clean/$TODAY"
WEB_DIR="/var/www/pipeline"
LOG_FILE="$BASE_DIR/logs/pipeline.log"

echo "[$(date '+%Y-%m-%d %H:%M:%S')] === TAHAP 4: GENERATE WEB DASHBOARD ===" | tee -a "$LOG_FILE"

WEATHER_CSV="$CLEAN_DIR/surabaya_weather_clean.csv"
TRAFFIC_CSV="$CLEAN_DIR/apache_traffic_clean.csv"
SUMMARY_TXT="$CLEAN_DIR/weather_summary.txt"

cp "$WEATHER_CSV" "$WEB_DIR/surabaya_weather_latest.csv"
[ -f "$TRAFFIC_CSV" ] && cp "$TRAFFIC_CSV" "$WEB_DIR/apache_traffic_latest.csv"

TOTAL_REC=$(grep -i "Total Hourly Records" "$SUMMARY_TXT" | awk -F':' '{print $2}' | xargs)
TEMP_MIN=$(grep -i "Minimum Temperature" "$SUMMARY_TXT" | awk -F':' '{print $2}' | xargs)
TEMP_MAX=$(grep -i "Maximum Temperature" "$SUMMARY_TXT" | awk -F':' '{print $2}' | xargs)
TEMP_MEAN=$(grep -i "Mean Temperature" "$SUMMARY_TXT" | awk -F':' '{print $2}' | xargs)
UPDATED_AT=$(date '+%Y-%m-%d %H:%M:%S')

cat << 'CSSEOF' > "$WEB_DIR/style.css"
body { font-family: system-ui, sans-serif; background: #f1f5f9; color: #1e293b; margin: 0; padding: 2rem; }
.container { max-width: 860px; margin: auto; background: #fff; padding: 2rem; border-radius: 12px; box-shadow: 0 4px 12px rgba(0,0,0,0.08); }
h1 { margin-top: 0; color: #0f172a; }
.badge { display: inline-block; padding: 4px 10px; background: #dcfce7; color: #166534; border-radius: 999px; font-weight: 700; font-size: 0.85rem; }
.cards { display: grid; grid-template-columns: repeat(4, 1fr); gap: 1rem; margin: 1.5rem 0; }
.card { background: #f8fafc; border: 1px solid #e2e8f0; border-radius: 8px; padding: 1rem; text-align: center; }
.card .label { font-size: 0.85rem; color: #64748b; }
.card .val { font-size: 1.3rem; font-weight: 700; color: #2563eb; margin-top: 4px; }
.actions { display: flex; gap: 0.75rem; flex-wrap: wrap; margin-bottom: 1.5rem; }
.btn { display: inline-block; padding: 10px 16px; background: #2563eb; color: #fff; text-decoration: none; border-radius: 6px; font-weight: 600; }
.btn.sec { background: #0f766e; }
table { width: 100%; border-collapse: collapse; margin-top: 0.75rem; }
th, td { border: 1px solid #e2e8f0; padding: 8px 12px; text-align: left; }
th { background: #f8fafc; }
CSSEOF

TABLE_ROWS=$(tail -n +2 "$WEATHER_CSV" | head -n 10 | awk -F',' '{printf "<tr><td>%s</td><td>%s &deg;C</td><td>%s%%</td><td>%s km/h</td></tr>\n", $1, $2, $3, $4}')

cat << HTMLEOF > "$WEB_DIR/index.html"
<!DOCTYPE html>
<html lang="id">
<head>
  <meta charset="UTF-8">
  <title>Self-Hosted Data Portal - Surabaya Weather</title>
  <link rel="stylesheet" href="style.css">
</head>
<body>
  <div class="container">
    <h1>Portal Data Cuaca &amp; Traffic Web Server</h1>
    <p>Status Pipeline: <span class="badge">HEALTHY</span> &nbsp;|&nbsp; Terakhir diperbarui: $UPDATED_AT</p>
    <div class="cards">
      <div class="card"><div class="label">Total Data</div><div class="val">$TOTAL_REC Jam</div></div>
      <div class="card"><div class="label">Suhu Rata-Rata</div><div class="val">$TEMP_MEAN</div></div>
      <div class="card"><div class="label">Suhu Minimum</div><div class="val">$TEMP_MIN</div></div>
      <div class="card"><div class="label">Suhu Maksimum</div><div class="val">$TEMP_MAX</div></div>
    </div>
    <div class="actions">
      <a class="btn" href="surabaya_weather_latest.csv" download>Unduh Data Cuaca Bersih (CSV)</a>
      <a class="btn sec" href="apache_traffic_latest.csv" download>Unduh Data Traffic Apache (CSV)</a>
    </div>
    <h2>Pratinjau 10 Jam Pertama</h2>
    <table>
      <tr><th>Waktu</th><th>Suhu</th><th>Kelembapan</th><th>Kecepatan Angin</th></tr>
      $TABLE_ROWS
    </table>
  </div>
</body>
</html>
HTMLEOF

echo "[OK] Dashboard web berhasil diperbarui di $WEB_DIR/index.html" | tee -a "$LOG_FILE"
