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

mkdir -p "$WEB_DIR"

# Menyalin data CSV ke folder website
cp "$WEATHER_CSV" "$WEB_DIR/surabaya_weather_latest.csv"

if [ -f "$TRAFFIC_CSV" ]; then
    cp "$TRAFFIC_CSV" "$WEB_DIR/apache_traffic_latest.csv"
    TRAFFIC_BUTTON='<a class="btn btn-green" href="apache_traffic_latest.csv" download><svg class="ic" aria-hidden="true"><use href="#i-download"/></svg>Unduh Data Traffic Apache</a>'
    TRAFFIC_NOTIF='<li><span class="n-ic green"><svg class="ic" aria-hidden="true"><use href="#i-check"/></svg></span><div><b>Data traffic siap</b><small>File traffic Apache bisa diunduh.</small></div></li>'
else
    TRAFFIC_BUTTON='<span class="btn btn-disabled">Data Traffic Belum Tersedia</span>'
    TRAFFIC_NOTIF='<li><span class="n-ic orange"><svg class="ic" aria-hidden="true"><use href="#i-alert"/></svg></span><div><b>Data traffic belum ada</b><small>File traffic Apache belum dibuat oleh pipeline.</small></div></li>'
fi

# Foto profil: kalau ada file assets/avatar.(png|jpg|jpeg|webp) di folder proyek, file itu dipakai.
# Kalau belum ada, dipakai ilustrasi avatar bawaan.
AVATAR_HTML='<svg class="avatar-svg" viewBox="0 0 48 48" role="img" aria-label="Foto profil"><rect width="48" height="48" fill="#dde4ec"/><path d="M5 48c1-10 9-14 19-14s18 4 19 14z" fill="#f6b73c"/><path d="M20 34l4 5 4-5z" fill="#ffffff"/><path d="M23 36h2l1.3 9h-4.6z" fill="#2f6fe4"/><rect x="20.5" y="27" width="7" height="8" rx="3" fill="#e9a77c"/><circle cx="24" cy="21" r="9" fill="#f2b88f"/><path d="M14.6 21c-1-8 4.6-12.4 10.4-11.8 5.2.5 8.6 4.2 8.4 9.6-2-3.2-5-5-9-5-4.2 0-7.4 2.2-9.8 7.2z" fill="#5a3a22"/><circle cx="20.5" cy="22" r="1" fill="#3a2a20"/><circle cx="27.5" cy="22" r="1" fill="#3a2a20"/><path d="M21.5 25.6q2.5 2 5 0" stroke="#3a2a20" stroke-width="1.2" fill="none" stroke-linecap="round"/></svg>'

for ext in png jpg jpeg webp; do
    if [ -f "$BASE_DIR/assets/avatar.$ext" ]; then
        cp "$BASE_DIR/assets/avatar.$ext" "$WEB_DIR/avatar.$ext"
        AVATAR_HTML="<img src=\"avatar.$ext\" alt=\"Foto profil\">"
        break
    fi
done

# Mengambil ringkasan statistik cuaca
TOTAL_REC=$(grep -i "Total Hourly Records" "$SUMMARY_TXT" | awk -F':' '{print $2}' | xargs)
TEMP_MIN=$(grep -i "Minimum Temperature" "$SUMMARY_TXT" | awk -F':' '{print $2}' | xargs)
TEMP_MAX=$(grep -i "Maximum Temperature" "$SUMMARY_TXT" | awk -F':' '{print $2}' | xargs)
TEMP_MEAN=$(grep -i "Mean Temperature" "$SUMMARY_TXT" | awk -F':' '{print $2}' | xargs)
UPDATED_AT=$(date '+%d %B %Y, %H:%M:%S')

# Membuat baris tabel dari 10 data cuaca pertama
TABLE_ROWS=$(tail -n +2 "$WEATHER_CSV" | head -n 10 | awk -F',' '{
    printf "<tr><td>%s</td><td><strong>%.2f °C</strong></td><td>%s%%</td><td>%s km/h</td></tr>\n", $1, $2, $3, $4
}')

# Membuat titik grafik dari 10 data suhu pertama
CHART_POINTS=$(tail -n +2 "$WEATHER_CSV" | head -n 10 | awk -F',' '
{
    value[NR] = $2 + 0
    if (NR == 1 || value[NR] < min) min = value[NR]
    if (NR == 1 || value[NR] > max) max = value[NR]
    count = NR
}
END {
    range = max - min
    if (range == 0) range = 1

    for (i = 1; i <= count; i++) {
        x = 55 + (i - 1) * 46
        y = 115 - ((value[i] - min) / range) * 85
        printf "%.1f,%.1f ", x, y
    }
}')

# Membuat file CSS dashboard
# Membuat titik grafik kelembapan dari 10 data pertama
CHART_HUMIDITY_POINTS=$(tail -n +2 "$WEATHER_CSV" | head -n 10 | awk -F',' '
{
    value[NR] = $3 + 0
    if (NR == 1 || value[NR] < min) min = value[NR]
    if (NR == 1 || value[NR] > max) max = value[NR]
    count = NR
}
END {
    range = max - min
    if (range == 0) range = 1

    for (i = 1; i <= count; i++) {
        x = 55 + (i - 1) * 46
        y = 115 - ((value[i] - min) / range) * 85
        printf "%.1f,%.1f ", x, y
    }
}')

# Membuat titik grafik kecepatan angin dari 10 data pertama
CHART_WIND_POINTS=$(tail -n +2 "$WEATHER_CSV" | head -n 10 | awk -F',' '
{
    value[NR] = $4 + 0
    if (NR == 1 || value[NR] < min) min = value[NR]
    if (NR == 1 || value[NR] > max) max = value[NR]
    count = NR
}
END {
    range = max - min
    if (range == 0) range = 1

    for (i = 1; i <= count; i++) {
        x = 55 + (i - 1) * 46
        y = 115 - ((value[i] - min) / range) * 85
        printf "%.1f,%.1f ", x, y
    }
}')
CHART_LABELS=$(tail -n +2 "$WEATHER_CSV" | head -n 10 | awk -F',' '{ sub(/.*T/, "", $1); printf "\"%s\",", $1 }')
CHART_TEMP_VALS=$(tail -n +2 "$WEATHER_CSV" | head -n 10 | awk -F',' '{ printf "%.1f,", $2+0 }')
CHART_HUM_VALS=$(tail -n +2 "$WEATHER_CSV" | head -n 10 | awk -F',' '{ printf "%.0f,", $3+0 }')
CHART_WIND_VALS=$(tail -n +2 "$WEATHER_CSV" | head -n 10 | awk -F',' '{ printf "%.1f,", $4+0 }')
cat << 'CSSEOF' > "$WEB_DIR/style.css"
/* ===== TEMA: warna disimpan sebagai variabel ===== */
:root {
    --bg: #f5f7fb;
    --surface: #ffffff;
    --surface-soft: #f6f8fc;
    --border: #edf0f5;
    --border-strong: #dbe3f0;
    --text: #202b3c;
    --text-soft: #536176;
    --muted: #8793a5;
    --nav: #68778c;
    --accent: #5d87ff;
    --primary: #5d87ff;
    --shadow: 0 3px 12px rgba(30, 50, 80, 0.035);
    --menu-shadow: 0 14px 34px rgba(30, 50, 80, 0.16);

    --blue-bg: #edf3ff;   --blue-fg: #5d87ff;
    --orange-bg: #fff3e8; --orange-fg: #f59e0b;
    --cyan-bg: #e8faff;   --cyan-fg: #06a6c8;
    --green-bg: #e9f9f1;  --green-fg: #16a36a;

    --status-bg: #e8f8ef;
    --status-fg: #15945b;
    --disabled-bg: #e8edf4;
    --disabled-fg: #8793a5;
    --grid: #e3e8f1;

    --welcome-a: #e3eeff;
    --welcome-b: #f4f8ff;
    --welcome-glow: rgba(255, 255, 255, 0.7);
    --cloud: #ffffff;
    --blob-a: rgba(93, 135, 255, 0.20);
    --blob-b: rgba(6, 166, 200, 0.14);
    --dots: rgba(93, 135, 255, 0.22);
    color-scheme: light;
}

[data-theme="dark"] {
    --bg: #0e1522;
    --surface: #161f30;
    --surface-soft: #1b2639;
    --border: #233049;
    --border-strong: #2e3d5a;
    --text: #e8edf7;
    --text-soft: #aab6cb;
    --muted: #8190a8;
    --nav: #97a5bd;
    --primary: #7a9dff;
    --shadow: 0 3px 16px rgba(0, 0, 0, 0.28);
    --menu-shadow: 0 14px 34px rgba(0, 0, 0, 0.55);

    --blue-bg: rgba(111, 148, 255, 0.16);  --blue-fg: #8fb0ff;
    --orange-bg: rgba(245, 158, 11, 0.16); --orange-fg: #fbbf4a;
    --cyan-bg: rgba(6, 166, 200, 0.16);    --cyan-fg: #38d0ee;
    --green-bg: rgba(22, 163, 106, 0.18);  --green-fg: #3fd69a;

    --status-bg: rgba(22, 163, 106, 0.16);
    --status-fg: #3fd69a;
    --disabled-bg: #232f46;
    --disabled-fg: #7f8da6;
    --grid: #26334d;

    --welcome-a: #1b2b52;
    --welcome-b: #141e38;
    --welcome-glow: rgba(111, 148, 255, 0.22);
    --cloud: #34487a;
    --blob-a: rgba(93, 135, 255, 0.20);
    --blob-b: rgba(6, 166, 200, 0.11);
    --dots: rgba(143, 176, 255, 0.13);
    color-scheme: dark;
}

* {
    box-sizing: border-box;
}

body {
    margin: 0;
    font-family: Inter, "Segoe UI", Arial, sans-serif;
    background: var(--bg);
    color: var(--text);
    position: relative;
    transition: background-color 0.25s ease, color 0.25s ease;
}

svg.ic {
    width: 20px;
    height: 20px;
    flex-shrink: 0;
}

:focus-visible {
    outline: 2px solid var(--accent);
    outline-offset: 2px;
}

/* ===== HIASAN LATAR BELAKANG ===== */
.bg-deco {
    position: fixed;
    inset: 0;
    z-index: 0;
    overflow: hidden;
    pointer-events: none;
}

.bg-deco::before,
.bg-deco::after {
    content: "";
    position: absolute;
    border-radius: 50%;
}

.bg-deco::before {
    width: 560px;
    height: 560px;
    right: -140px;
    top: -200px;
    background: radial-gradient(circle, var(--blob-a), transparent 70%);
}

.bg-deco::after {
    width: 480px;
    height: 480px;
    left: 180px;
    bottom: -220px;
    background: radial-gradient(circle, var(--blob-b), transparent 70%);
}

.bg-dots {
    position: absolute;
    inset: 0;
    background-image: radial-gradient(var(--dots) 1.3px, transparent 1.3px);
    background-size: 24px 24px;
    -webkit-mask-image: linear-gradient(to bottom, #000, transparent 50%);
    mask-image: linear-gradient(to bottom, #000, transparent 50%);
}

.layout {
    display: flex;
    min-height: 100vh;
    position: relative;
    z-index: 1;
}

/* ===== SIDEBAR ===== */
.sidebar {
    width: 245px;
    background: var(--surface);
    border-right: 1px solid var(--border);
    padding: 28px 20px 22px;
    flex-shrink: 0;
    display: flex;
    flex-direction: column;
    position: sticky;
    top: 0;
    align-self: flex-start;
    height: 100vh;
    overflow-y: auto;
    transition: background-color 0.25s ease, border-color 0.25s ease;
}

.brand {
    display: flex;
    align-items: center;
    gap: 12px;
    font-size: 21px;
    font-weight: 750;
    margin-bottom: 45px;
    color: var(--text);
}

.brand-icon {
    width: 42px;
    height: 42px;
    display: grid;
    place-items: center;
    border-radius: 13px;
    background: var(--accent);
    color: white;
    box-shadow: 0 6px 16px rgba(93, 135, 255, 0.35);
}

.brand-icon svg.ic {
    width: 23px;
    height: 23px;
}

.nav-title {
    color: var(--muted);
    font-size: 11px;
    font-weight: 800;
    letter-spacing: 1.2px;
    margin: 25px 0 12px;
}

.nav-item {
    display: flex;
    align-items: center;
    gap: 12px;
    padding: 12px 14px;
    margin-bottom: 7px;
    border-radius: 9px;
    color: var(--nav);
    text-decoration: none;
    font-size: 14px;
    transition: background-color 0.2s ease, color 0.2s ease;
}

.nav-item:hover {
    background: var(--surface-soft);
    color: var(--text);
}

.nav-item.active {
    background: var(--accent);
    color: white;
    font-weight: 650;
}

.side-card {
    margin-top: auto;
    padding: 16px;
    border-radius: 13px;
    background: linear-gradient(135deg, var(--welcome-a), var(--welcome-b));
    border: 1px solid var(--border);
    font-size: 12px;
    color: var(--text-soft);
    position: relative;
    overflow: hidden;
}

.side-card::after {
    content: "";
    position: absolute;
    right: -22px;
    top: -22px;
    width: 80px;
    height: 80px;
    border-radius: 50%;
    background: var(--welcome-glow);
}

.side-card strong {
    display: flex;
    align-items: center;
    gap: 8px;
    color: var(--text);
    font-size: 13px;
    margin-bottom: 5px;
    position: relative;
    z-index: 1;
}

.side-card span.note {
    position: relative;
    z-index: 1;
    display: block;
    line-height: 1.5;
}

.live-dot {
    width: 8px;
    height: 8px;
    border-radius: 50%;
    background: var(--green-fg);
    box-shadow: 0 0 0 4px var(--green-bg);
}

/* ===== KONTEN UTAMA ===== */
.main {
    flex: 1;
    min-width: 0;
    padding: 30px;
}

.topbar {
    display: flex;
    justify-content: space-between;
    align-items: center;
    margin-bottom: 30px;
    gap: 15px;
}

.topbar h1 {
    font-size: 25px;
    margin: 0;
}

.topbar p {
    color: var(--muted);
    margin: 7px 0 0;
    font-size: 13px;
}

.top-actions {
    display: flex;
    align-items: center;
    gap: 10px;
    flex-shrink: 0;
}

.status {
    display: inline-flex;
    align-items: center;
    gap: 8px;
    background: var(--status-bg);
    color: var(--status-fg);
    padding: 9px 15px;
    border-radius: 30px;
    font-size: 12px;
    font-weight: 750;
    margin-right: 6px;
}

.status .live-dot {
    width: 7px;
    height: 7px;
    background: var(--status-fg);
    box-shadow: none;
}

/* Tombol ikon di pojok kanan atas (tema, lonceng) */
.icon-btn {
    position: relative;
    width: 42px;
    height: 42px;
    display: grid;
    place-items: center;
    border: none;
    border-radius: 50%;
    background: transparent;
    color: var(--text-soft);
    cursor: pointer;
    transition: background-color 0.2s ease, color 0.2s ease;
}

.icon-btn:hover {
    background: var(--surface);
    color: var(--text);
}

.icon-btn svg.ic {
    width: 24px;
    height: 24px;
}

#theme-toggle .ic-sun {
    display: none;
}

[data-theme="dark"] #theme-toggle .ic-sun {
    display: block;
}

[data-theme="dark"] #theme-toggle .ic-moon {
    display: none;
}

.dot {
    position: absolute;
    top: 7px;
    right: 8px;
    width: 11px;
    height: 11px;
    border-radius: 50%;
    background: #5d87ff;
    border: 2px solid var(--bg);
}

.dot[hidden] {
    display: none;
}

.avatar {
    width: 44px;
    height: 44px;
    border-radius: 50%;
    overflow: hidden;
    background: #dde4ec;
    border: 2px solid var(--surface);
    box-shadow: 0 2px 8px rgba(30, 50, 80, 0.12);
    flex-shrink: 0;
}

.avatar img,
.avatar svg {
    width: 100%;
    height: 100%;
    object-fit: cover;
    display: block;
}

/* Tombol menu (hanya tampil di HP) */
.menu-btn {
    display: none;
    margin-left: -8px;
}

.top-left {
    display: flex;
    align-items: center;
    gap: 8px;
    min-width: 0;
}

.scrim {
    display: none;
}

/* Menu notifikasi */
.notif {
    position: relative;
}

.notif-menu {
    position: absolute;
    right: -8px;
    top: calc(100% + 12px);
    width: min(340px, calc(100vw - 36px));
    background: var(--surface);
    border: 1px solid var(--border);
    border-radius: 14px;
    box-shadow: var(--menu-shadow);
    z-index: 30;
    overflow: hidden;
}

.notif-menu[hidden] {
    display: none;
}

.notif-head {
    padding: 15px 18px;
    font-size: 14px;
    font-weight: 700;
    border-bottom: 1px solid var(--border);
}

.notif-menu ul {
    list-style: none;
    margin: 0;
    padding: 6px;
}

.notif-menu li {
    display: flex;
    gap: 12px;
    padding: 12px;
    border-radius: 10px;
    align-items: flex-start;
}

.notif-menu li:hover {
    background: var(--surface-soft);
}

.notif-menu b {
    display: block;
    font-size: 13px;
    margin-bottom: 3px;
}

.notif-menu small {
    display: block;
    color: var(--muted);
    font-size: 12px;
    line-height: 1.45;
}

.n-ic {
    width: 34px;
    height: 34px;
    display: grid;
    place-items: center;
    border-radius: 10px;
    flex-shrink: 0;
}

.n-ic svg.ic {
    width: 18px;
    height: 18px;
}

/* ===== BANNER SELAMAT DATANG ===== */
.welcome {
    background: linear-gradient(110deg, var(--welcome-a), var(--welcome-b));
    border: 1px solid var(--border);
    border-radius: 15px;
    padding: 23px 27px;
    margin-bottom: 25px;
    display: flex;
    justify-content: space-between;
    align-items: center;
    gap: 20px;
    position: relative;
    overflow: hidden;
    transition: background 0.25s ease;
}

.welcome::before {
    content: "";
    position: absolute;
    right: -50px;
    top: -90px;
    width: 300px;
    height: 300px;
    border-radius: 50%;
    background: radial-gradient(circle, var(--welcome-glow), transparent 68%);
}

.welcome > div {
    position: relative;
    z-index: 1;
}

.welcome h2 {
    margin: 0 0 8px;
    font-size: 20px;
}

.welcome p {
    color: var(--muted);
    margin: 0;
    font-size: 13px;
}

.welcome-art {
    width: 210px;
    height: auto;
    flex-shrink: 0;
    position: relative;
    z-index: 1;
}

.cloud {
    fill: var(--cloud);
    filter: drop-shadow(0 4px 6px rgba(93, 135, 255, 0.2));
}

.art-night {
    display: none;
}

[data-theme="dark"] .art-day {
    display: none;
}

[data-theme="dark"] .art-night {
    display: inline;
}

.cloud-a {
    animation: drift 9s ease-in-out infinite;
}

.cloud-b {
    animation: drift 11s ease-in-out infinite reverse;
}

.star {
    animation: twinkle 3.6s ease-in-out infinite;
}

@keyframes drift {
    0%, 100% { transform: translateX(0); }
    50% { transform: translateX(9px); }
}

@keyframes twinkle {
    0%, 100% { opacity: 1; }
    50% { opacity: 0.25; }
}

/* ===== KARTU STATISTIK ===== */
.cards {
    display: grid;
    grid-template-columns: repeat(4, minmax(0, 1fr));
    gap: 18px;
    margin-bottom: 23px;
}

.card {
    position: relative;
    overflow: hidden;
    background: var(--surface);
    border: 1px solid var(--border);
    border-radius: 13px;
    padding: 21px;
    box-shadow: var(--shadow);
    transition: background-color 0.25s ease, border-color 0.25s ease;
}

.card::after {
    content: "";
    position: absolute;
    right: -28px;
    bottom: -28px;
    width: 96px;
    height: 96px;
    border-radius: 50%;
    background: var(--tint);
    opacity: 0.55;
}

.card > * {
    position: relative;
    z-index: 1;
}

.tint-blue { --tint: var(--blue-bg); }
.tint-orange { --tint: var(--orange-bg); }
.tint-cyan { --tint: var(--cyan-bg); }
.tint-green { --tint: var(--green-bg); }

.card-top {
    display: flex;
    justify-content: space-between;
    align-items: center;
    margin-bottom: 17px;
}

.card-icon {
    width: 43px;
    height: 43px;
    display: grid;
    place-items: center;
    border-radius: 12px;
    font-size: 21px;
}

.blue { background: var(--blue-bg); color: var(--blue-fg); }
.orange { background: var(--orange-bg); color: var(--orange-fg); }
.cyan { background: var(--cyan-bg); color: var(--cyan-fg); }
.green { background: var(--green-bg); color: var(--green-fg); }

.card-label {
    color: var(--muted);
    font-size: 13px;
}

.card-value {
    font-size: 25px;
    font-weight: 750;
    margin-top: 7px;
    color: var(--text);
}

/* ===== PANEL ===== */
.panels {
    display: grid;
    grid-template-columns: 1.7fr 1fr;
    gap: 20px;
    margin-bottom: 23px;
}

.panel {
    background: var(--surface);
    border: 1px solid var(--border);
    border-radius: 13px;
    padding: 23px;
    box-shadow: var(--shadow);
    min-width: 0;
    transition: background-color 0.25s ease, border-color 0.25s ease;
}

.panel h3 {
    font-size: 17px;
    margin: 0 0 7px;
}

.panel-subtitle {
    font-size: 12px;
    color: var(--muted);
    margin-bottom: 20px;
}

.chart {
    width: 100%;
    height: auto;
    overflow: visible;
    color: var(--primary);
}

.chart-grid {
    stroke: var(--grid);
    stroke-width: 1;
    stroke-dasharray: 4 5;
}

.chart-line {
    fill: none;
    stroke: currentColor;
    stroke-width: 3;
    stroke-linecap: round;
    stroke-linejoin: round;
}

.chart-area {
    fill: url(#chartFill);
}

.chart-dot {
    fill: var(--surface);
    stroke: currentColor;
    stroke-width: 2.5;
}

.chart-controls {
    display: flex;
    flex-wrap: wrap;
    gap: 8px;
    margin: 14px 0;
}

.chart-btn {
    padding: 8px 14px;
    border: 1px solid var(--border-strong);
    border-radius: 8px;
    background: var(--surface);
    color: var(--text-soft);
    cursor: pointer;
    font-size: 12px;
    font-family: inherit;
    transition: background-color 0.2s ease, color 0.2s ease, border-color 0.2s ease;
}

.chart-btn:hover,
.chart-btn.active {
    background: var(--accent);
    color: #ffffff;
    border-color: var(--accent);
}

/* ===== KOTAK UNDUHAN ===== */
.dl-box {
    padding: 18px;
    border-radius: 10px;
    margin-bottom: 13px;
}

.dl-box:last-child {
    margin-bottom: 0;
}

.dl-box.blue { background: var(--blue-bg); color: var(--text); }
.dl-box.green { background: var(--green-bg); color: var(--text); }

.dl-icon {
    width: 40px;
    height: 40px;
    display: grid;
    place-items: center;
    border-radius: 11px;
    background: var(--surface);
    margin-bottom: 10px;
}

.dl-box.blue .dl-icon { color: var(--blue-fg); }
.dl-box.green .dl-icon { color: var(--green-fg); }

.dl-box p {
    font-size: 12px;
    color: var(--muted);
    margin: 6px 0 14px;
}

/* ===== TABEL ===== */
.table-panel {
    background: var(--surface);
    border: 1px solid var(--border);
    border-radius: 13px;
    padding: 23px;
    overflow: hidden;
    box-shadow: var(--shadow);
    transition: background-color 0.25s ease, border-color 0.25s ease;
}

.table-panel h3 {
    margin: 0 0 7px;
    font-size: 17px;
}

.table-wrap {
    overflow-x: auto;
}

table {
    width: 100%;
    border-collapse: collapse;
    margin-top: 17px;
    min-width: 550px;
}

th {
    background: var(--surface-soft);
    color: var(--muted);
    font-size: 12px;
    font-weight: 700;
    text-align: left;
    padding: 14px;
}

td {
    padding: 14px;
    border-bottom: 1px solid var(--border);
    font-size: 13px;
    color: var(--text-soft);
}

td strong {
    color: var(--text);
}

tr:last-child td {
    border-bottom: none;
}

/* ===== TOMBOL UNDUH ===== */
.btn {
    display: inline-flex;
    align-items: center;
    gap: 9px;
    padding: 11px 16px;
    border-radius: 8px;
    background: var(--accent);
    color: white;
    text-decoration: none;
    font-size: 13px;
    font-weight: 650;
}

.btn svg.ic {
    width: 17px;
    height: 17px;
}

.btn-green {
    background: #16a36a;
}

.btn-disabled {
    background: var(--disabled-bg);
    color: var(--disabled-fg);
}

.footer {
    color: var(--muted);
    font-size: 11px;
    text-align: center;
    margin-top: 28px;
}

/* ===== RESPONSIF ===== */
@media (max-width: 1050px) {
    .cards {
        grid-template-columns: repeat(2, 1fr);
    }

    .panels {
        grid-template-columns: 1fr;
    }
}

@media (max-width: 700px) {
    .sidebar {
        position: fixed;
        top: 0;
        left: 0;
        bottom: 0;
        height: auto;
        z-index: 50;
        transform: translateX(-105%);
        visibility: hidden;
        transition: transform 0.25s ease, visibility 0s linear 0.25s;
    }

    .sidebar.open {
        transform: translateX(0);
        visibility: visible;
        box-shadow: var(--menu-shadow);
        transition: transform 0.25s ease, visibility 0s;
    }

    .menu-btn {
        display: grid;
    }

    .scrim {
        display: block;
        position: fixed;
        inset: 0;
        z-index: 40;
        background: rgba(8, 12, 22, 0.5);
        opacity: 0;
        pointer-events: none;
        transition: opacity 0.25s ease;
    }

    .scrim.show {
        opacity: 1;
        pointer-events: auto;
    }

    .main {
        padding: 18px;
    }

    .cards {
        grid-template-columns: 1fr 1fr;
        gap: 10px;
    }

    .card {
        padding: 15px;
    }

    .card-value {
        font-size: 20px;
    }

    .topbar h1 {
        font-size: 20px;
    }

    .topbar p {
        display: none;
    }

    .status {
        display: none;
    }

    .top-actions {
        gap: 4px;
    }

    .welcome {
        padding: 19px;
    }

    .welcome-art {
        width: 130px;
    }

    .notif-menu {
        position: fixed;
        left: 12px;
        right: 12px;
        top: 74px;
        width: auto;
    }
}

@media (max-width: 480px) {
    .welcome-art {
        display: none;
    }
}

@media (max-width: 400px) {
    .cards {
        grid-template-columns: 1fr;
    }
}

/* Hormati pengguna yang mematikan animasi di perangkatnya */
@media (prefers-reduced-motion: reduce) {
    *, *::before, *::after {
        animation: none !important;
        transition: none !important;
    }
}
CSSEOF

cat << 'JSEOF' > "$WEB_DIR/app.js"
(function () {
    var root = document.documentElement;
    var THEME_KEY = "wsoj-theme";
    var SEEN_KEY = "wsoj-notif-seen";

    /* ===== Mode terang / gelap ===== */
    var toggle = document.getElementById("theme-toggle");

    function isDark() {
        return root.getAttribute("data-theme") === "dark";
    }

    function refreshThemeUI() {
        var dark = isDark();
        if (toggle) {
            var label = dark ? "Ganti ke mode terang" : "Ganti ke mode gelap";
            toggle.setAttribute("aria-label", label);
            toggle.setAttribute("title", label);
        }
        var meta = document.querySelector('meta[name="theme-color"]');
        if (meta) meta.setAttribute("content", dark ? "#0e1522" : "#f5f7fb");
    }

    function setTheme(theme, save) {
        root.setAttribute("data-theme", theme);
        if (save) {
            try { localStorage.setItem(THEME_KEY, theme); } catch (e) {}
        }
        refreshThemeUI();
    }

    if (toggle) {
        toggle.addEventListener("click", function () {
            setTheme(isDark() ? "light" : "dark", true);
        });
    }

    // Kalau pengguna belum memilih sendiri, ikuti pengaturan perangkat
    if (window.matchMedia) {
        var mq = window.matchMedia("(prefers-color-scheme: dark)");
        var onSystemChange = function (e) {
            var saved = null;
            try { saved = localStorage.getItem(THEME_KEY); } catch (err) {}
            if (!saved) setTheme(e.matches ? "dark" : "light", false);
        };
        if (mq.addEventListener) mq.addEventListener("change", onSystemChange);
    }

    refreshThemeUI();

    /* ===== Menu samping di HP ===== */
    var sidebar = document.getElementById("sidebar");
    var scrim = document.getElementById("scrim");
    var menuBtn = document.getElementById("menu-btn");

    function setSidebar(open) {
        if (!sidebar || !scrim || !menuBtn) return;
        sidebar.classList.toggle("open", open);
        scrim.classList.toggle("show", open);
        menuBtn.setAttribute("aria-expanded", open ? "true" : "false");
    }

    if (sidebar && scrim && menuBtn) {
        menuBtn.addEventListener("click", function () {
            setSidebar(!sidebar.classList.contains("open"));
        });
        scrim.addEventListener("click", function () { setSidebar(false); });
        sidebar.querySelectorAll("a").forEach(function (link) {
            link.addEventListener("click", function () { setSidebar(false); });
        });
        document.addEventListener("keydown", function (e) {
            if (e.key === "Escape") setSidebar(false);
        });
        window.addEventListener("resize", function () {
            if (window.innerWidth > 700) setSidebar(false);
        });
    }

    /* ===== Notifikasi (lonceng) ===== */
    var bell = document.getElementById("notif-btn");
    var menu = document.getElementById("notif-menu");
    var dot = document.getElementById("notif-dot");
    var stamp = document.body.getAttribute("data-updated") || "";

    function hasUnread() {
        try { return localStorage.getItem(SEEN_KEY) !== stamp; } catch (e) { return true; }
    }

    function markSeen() {
        try { localStorage.setItem(SEEN_KEY, stamp); } catch (e) {}
        if (dot) dot.hidden = true;
    }

    function closeMenu() {
        if (!menu || menu.hidden) return;
        menu.hidden = true;
        bell.setAttribute("aria-expanded", "false");
    }

    if (bell && menu) {
        if (dot) dot.hidden = !hasUnread();

        bell.addEventListener("click", function (e) {
            e.stopPropagation();
            if (menu.hidden) {
                menu.hidden = false;
                bell.setAttribute("aria-expanded", "true");
                markSeen();
            } else {
                closeMenu();
            }
        });

        menu.addEventListener("click", function (e) { e.stopPropagation(); });
        document.addEventListener("click", closeMenu);
        document.addEventListener("keydown", function (e) {
            if (e.key === "Escape") {
                closeMenu();
                bell.focus();
            }
        });
    }

    /* ===== Grafik ===== */
    var data = window.CHART_DATA;
    if (!data) return;

    var NS = "http://www.w3.org/2000/svg";
    var chart = document.getElementById("chart");
    var chartTitle = document.getElementById("chart-title");
    var chartLine = document.getElementById("chart-line");
    var chartArea = document.getElementById("chart-area");
    var chartDots = document.getElementById("chart-dots");
    var chartLabels = document.getElementById("chart-labels");
    var chartButtons = document.querySelectorAll(".chart-btn");
    function addT(p, x, y, t, a, sz, c) {
        var el = document.createElementNS(NS, "text");
        el.setAttribute("x", x); el.setAttribute("y", y);
        el.setAttribute("text-anchor", a); el.setAttribute("font-size", sz);
        el.setAttribute("fill", c); el.setAttribute("font-family", "sans-serif");
        el.textContent = t; p.appendChild(el);
    }
    function drawDots(item) {
        while (chartDots.firstChild) chartDots.removeChild(chartDots.firstChild);
        while (chartLabels.firstChild) chartLabels.removeChild(chartLabels.firstChild);
        var vals = item.values || [], xl = data.labels || [];
        if (vals.length) {
            var mn = Math.min.apply(null, vals), mx = Math.max.apply(null, vals), d = item.unit === "%" ? 0 : 1;
            addT(chartLabels, "46", "33", mx.toFixed(d) + item.unit, "end", "9.5", "var(--text-soft)");
            addT(chartLabels, "46", "75", ((mn + mx) / 2).toFixed(d) + item.unit, "end", "9.5", "var(--text-soft)");
            addT(chartLabels, "46", "118", mn.toFixed(d) + item.unit, "end", "9.5", "var(--text-soft)");
        }
        item.points.trim().split(/\s+/).forEach(function (p, i) {
            var xy = p.split(","); if (xy.length < 2) return;
            var c = document.createElementNS(NS, "circle");
            c.setAttribute("cx", xy[0]); c.setAttribute("cy", xy[1]);
            c.setAttribute("r", "4"); c.setAttribute("class", "chart-dot");
            chartDots.appendChild(c);
            if (vals[i] !== undefined) addT(chartLabels, xy[0], (parseFloat(xy[1]) - 9).toFixed(1), vals[i], "middle", "9.5", "var(--text)");
            if (xl[i] !== undefined) addT(chartLabels, xy[0], "151", xl[i], "middle", "9", "var(--text-soft)");
        });
    }
    function showChart(name) {
        var item = data[name]; if (!item) return;
        chartTitle.textContent = item.title;
        chartLine.setAttribute("points", item.points);
        chartArea.setAttribute("points", "55,135 " + item.points + " 469,135");
        chart.style.color = item.color; drawDots(item);
    }
    chartButtons.forEach(function (button) {
        button.addEventListener("click", function () {
            showChart(this.dataset.chart);
            chartButtons.forEach(function (btn) { btn.classList.remove("active"); });
            this.classList.add("active");
        });
    });

    showChart("temperature");
})();
JSEOF

cat << HTMLEOF > "$WEB_DIR/index.html"
<!DOCTYPE html>
<html lang="id" data-theme="light">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<meta name="theme-color" content="#f5f7fb">
<title>WSOJ Weather & Traffic Analytics</title>
<script>
/* Pasang tema sebelum halaman digambar supaya tidak berkedip */
(function () {
    var theme = "light";
    try {
        theme = localStorage.getItem("wsoj-theme");
        if (!theme) {
            theme = (window.matchMedia && window.matchMedia("(prefers-color-scheme: dark)").matches) ? "dark" : "light";
        }
    } catch (e) {}
    document.documentElement.setAttribute("data-theme", theme);
})();
</script>
<link rel="stylesheet" href="style.css">
</head>
<body data-updated="$UPDATED_AT">

<!-- Kumpulan ikon (dipakai ulang lewat <use>) -->
<svg width="0" height="0" style="position:absolute" aria-hidden="true">
<symbol id="i-grid" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="3" width="7" height="7" rx="1.5"/><rect x="14" y="3" width="7" height="7" rx="1.5"/><rect x="14" y="14" width="7" height="7" rx="1.5"/><rect x="3" y="14" width="7" height="7" rx="1.5"/></symbol>
<symbol id="i-cloud" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M18 10h-1.26A8 8 0 1 0 9 20h9a5 5 0 0 0 0-10z"/></symbol>
<symbol id="i-activity" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="22 12 18 12 15 21 9 3 6 12 2 12"/></symbol>
<symbol id="i-download" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4"/><polyline points="7 10 12 15 17 10"/><line x1="12" y1="15" x2="12" y2="3"/></symbol>
<symbol id="i-moon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 12.79A9 9 0 1 1 11.21 3 7 7 0 0 0 21 12.79z"/></symbol>
<symbol id="i-sun" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="5"/><line x1="12" y1="1" x2="12" y2="3"/><line x1="12" y1="21" x2="12" y2="23"/><line x1="4.22" y1="4.22" x2="5.64" y2="5.64"/><line x1="18.36" y1="18.36" x2="19.78" y2="19.78"/><line x1="1" y1="12" x2="3" y2="12"/><line x1="21" y1="12" x2="23" y2="12"/><line x1="4.22" y1="19.78" x2="5.64" y2="18.36"/><line x1="18.36" y1="5.64" x2="19.78" y2="4.22"/></symbol>
<symbol id="i-bell" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M18 8A6 6 0 0 0 6 8c0 7-3 9-3 9h18s-3-2-3-9"/><path d="M13.73 21a2 2 0 0 1-3.46 0"/></symbol>
<symbol id="i-thermo" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 14.76V3.5a2.5 2.5 0 0 0-5 0v11.26a4.5 4.5 0 1 0 5 0z"/></symbol>
<symbol id="i-down" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="23 18 13.5 8.5 8.5 13.5 1 6"/><polyline points="17 18 23 18 23 12"/></symbol>
<symbol id="i-up" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="23 6 13.5 15.5 8.5 10.5 1 18"/><polyline points="17 6 23 6 23 12"/></symbol>
<symbol id="i-database" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><ellipse cx="12" cy="5" rx="9" ry="3"/><path d="M21 12c0 1.66-4 3-9 3s-9-1.34-9-3"/><path d="M3 5v14c0 1.66 4 3 9 3s9-1.34 9-3V5"/></symbol>
<symbol id="i-check" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M22 11.08V12a10 10 0 1 1-5.93-9.14"/><polyline points="22 4 12 14.01 9 11.01"/></symbol>
<symbol id="i-alert" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M10.29 3.86L1.82 18a2 2 0 0 0 1.71 3h16.94a2 2 0 0 0 1.71-3L13.71 3.86a2 2 0 0 0-3.42 0z"/><line x1="12" y1="9" x2="12" y2="13"/><line x1="12" y1="17" x2="12.01" y2="17"/></symbol>
<symbol id="i-menu" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="3" y1="6" x2="21" y2="6"/><line x1="3" y1="12" x2="21" y2="12"/><line x1="3" y1="18" x2="21" y2="18"/></symbol>
</svg>

<!-- Hiasan latar belakang -->
<div class="bg-deco" aria-hidden="true"><div class="bg-dots"></div></div>

<div class="layout">

<div class="scrim" id="scrim"></div>

<aside class="sidebar" id="sidebar">

<div class="brand">
<div class="brand-icon"><svg class="ic" aria-hidden="true"><use href="#i-sun"/></svg></div>
<span>WSOJ Portal</span>
</div>

<div class="nav-title">MAIN MENU</div>

<a class="nav-item active" href="index.html"><svg class="ic" aria-hidden="true"><use href="#i-grid"/></svg>Dashboard</a>
<a class="nav-item" href="#weather"><svg class="ic" aria-hidden="true"><use href="#i-cloud"/></svg>Weather Data</a>
<a class="nav-item" href="#traffic"><svg class="ic" aria-hidden="true"><use href="#i-activity"/></svg>Traffic Data</a>

<div class="nav-title">DATA MANAGEMENT</div>

<a class="nav-item" href="surabaya_weather_latest.csv" download><svg class="ic" aria-hidden="true"><use href="#i-download"/></svg>Weather CSV</a>
<a class="nav-item" href="apache_traffic_latest.csv" download><svg class="ic" aria-hidden="true"><use href="#i-download"/></svg>Traffic CSV</a>

<div class="side-card">
<strong><span class="live-dot"></span>Pipeline aktif</strong>
<span class="note">Data cuaca diperbarui otomatis setiap pipeline dijalankan.</span>
</div>

</aside>

<main class="main">

<header class="topbar">

<div class="top-left">

<button class="icon-btn menu-btn" id="menu-btn" type="button" aria-label="Buka menu" aria-controls="sidebar" aria-expanded="false">
<svg class="ic" aria-hidden="true"><use href="#i-menu"/></svg>
</button>

<div>
<h1>Weather Analytics</h1>
<p>Monitoring cuaca Surabaya dan aktivitas web server</p>
</div>

</div>

<div class="top-actions">

<div class="status"><span class="live-dot"></span>SYSTEM HEALTHY</div>

<button class="icon-btn" id="theme-toggle" type="button" aria-label="Ganti ke mode gelap" title="Ganti ke mode gelap">
<svg class="ic ic-moon" aria-hidden="true"><use href="#i-moon"/></svg>
<svg class="ic ic-sun" aria-hidden="true"><use href="#i-sun"/></svg>
</button>

<div class="notif">
<button class="icon-btn" id="notif-btn" type="button" aria-label="Notifikasi" aria-haspopup="true" aria-expanded="false" aria-controls="notif-menu">
<svg class="ic" aria-hidden="true"><use href="#i-bell"/></svg>
<span class="dot" id="notif-dot"></span>
</button>
<div class="notif-menu" id="notif-menu" hidden>
<div class="notif-head">Notifikasi</div>
<ul>
<li><span class="n-ic blue"><svg class="ic" aria-hidden="true"><use href="#i-check"/></svg></span><div><b>Pipeline selesai</b><small>Dashboard diperbarui $UPDATED_AT</small></div></li>
<li><span class="n-ic cyan"><svg class="ic" aria-hidden="true"><use href="#i-database"/></svg></span><div><b>Data cuaca siap</b><small>$TOTAL_REC data per jam sudah dibersihkan.</small></div></li>
$TRAFFIC_NOTIF
</ul>
</div>
</div>

<div class="avatar">$AVATAR_HTML</div>

</div>

</header>

<section class="welcome">

<div>

<h2>Welcome to WSOJ Dashboard 👋</h2>

<p>Data monitoring yang diperbarui secara otomatis melalui pipeline.</p>

<p style="margin-top:10px">Terakhir diperbarui: $UPDATED_AT</p>

</div>

<svg class="welcome-art" viewBox="0 0 220 130" aria-hidden="true">
<defs>
<mask id="moonMask"><rect width="220" height="130" fill="#fff"/><circle cx="168" cy="46" r="26" fill="#000"/></mask>
</defs>
<g class="art-day">
<circle cx="150" cy="56" r="46" fill="#ffd27a" opacity=".28"/>
<circle cx="150" cy="56" r="30" fill="#ffc43d"/>
<g stroke="#ffc43d" stroke-width="4" stroke-linecap="round">
<line x1="188" y1="56" x2="197" y2="56"/>
<line x1="176.9" y1="82.9" x2="183.2" y2="89.2"/>
<line x1="150" y1="94" x2="150" y2="103"/>
<line x1="123.1" y1="82.9" x2="116.8" y2="89.2"/>
<line x1="112" y1="56" x2="103" y2="56"/>
<line x1="123.1" y1="29.1" x2="116.8" y2="22.8"/>
<line x1="150" y1="18" x2="150" y2="9"/>
<line x1="176.9" y1="29.1" x2="183.2" y2="22.8"/>
</g>
</g>
<g class="art-night">
<circle cx="150" cy="56" r="30" fill="#f6e7b0" mask="url(#moonMask)"/>
<circle class="star" cx="96" cy="30" r="2" fill="#fff"/>
<circle class="star" cx="122" cy="16" r="1.6" fill="#fff" style="animation-delay:1s"/>
<circle class="star" cx="196" cy="30" r="2" fill="#fff" style="animation-delay:2s"/>
<circle class="star" cx="204" cy="78" r="1.6" fill="#fff" style="animation-delay:.5s"/>
<circle class="star" cx="80" cy="62" r="1.8" fill="#fff" style="animation-delay:1.6s"/>
</g>
<g class="cloud cloud-a">
<circle cx="52" cy="98" r="13"/><circle cx="70" cy="90" r="17"/><circle cx="91" cy="99" r="12"/><rect x="52" y="98" width="39" height="13" rx="6.5"/>
</g>
<g class="cloud cloud-b">
<circle cx="138" cy="104" r="11"/><circle cx="154" cy="97" r="14"/><circle cx="171" cy="105" r="10"/><rect x="138" y="104" width="33" height="11" rx="5.5"/>
</g>
</svg>

</section>

<section class="cards">

<div class="card tint-blue">
<div class="card-top">
<span class="card-label">Total Data Cuaca</span>
<div class="card-icon blue">▤</div>
</div>
<div class="card-value">$TOTAL_REC</div>
<div class="card-label">Total data per jam</div>
</div>

<div class="card tint-orange">
<div class="card-top">
<span class="card-label">Suhu Rata-rata</span>
<div class="card-icon orange">🌡</div>
</div>
<div class="card-value">$TEMP_MEAN</div>
<div class="card-label">Temperatur rata-rata</div>
</div>

<div class="card tint-cyan">
<div class="card-top">
<span class="card-label">Suhu Minimum</span>
<div class="card-icon cyan">❄</div>
</div>
<div class="card-value">$TEMP_MIN</div>
<div class="card-label">Temperatur terendah</div>
</div>

<div class="card tint-green">
<div class="card-top">
<span class="card-label">Suhu Maksimum</span>
<div class="card-icon green">☀</div>
</div>
<div class="card-value">$TEMP_MAX</div>
<div class="card-label">Temperatur tertinggi</div>
</div>

</section>

<section class="panels" id="weather">

<div class="panel">

<h3 id="chart-title">Temperature Overview</h3>

<div class="panel-subtitle">Grafik 10 data cuaca pertama</div>

<div class="chart-controls">
<button class="chart-btn active" data-chart="temperature">Suhu (°C)</button>
<button class="chart-btn" data-chart="humidity">Kelembapan (%)</button>
<button class="chart-btn" data-chart="wind">Kecepatan Angin (km/h)</button>
</div>

<svg class="chart" id="chart" viewBox="0 0 500 162" role="img" aria-label="Grafik data cuaca">

<defs>
<linearGradient id="chartFill" x1="0" y1="0" x2="0" y2="1">
<stop offset="0%" stop-color="currentColor" stop-opacity=".28"/>
<stop offset="100%" stop-color="currentColor" stop-opacity="0"/>
</linearGradient>
</defs>

<line class="chart-grid" x1="50" y1="25" x2="485" y2="25"/>
<line class="chart-grid" x1="50" y1="65" x2="485" y2="65"/>
<line class="chart-grid" x1="50" y1="105" x2="485" y2="105"/>
<line class="chart-grid" x1="50" y1="135" x2="485" y2="135"/>

<polygon id="chart-area" class="chart-area" points="55,135 $CHART_POINTS 469,135"/>
<polyline id="chart-line" class="chart-line" points="$CHART_POINTS"/>
<g id="chart-labels"></g>
<g id="chart-dots"></g>

</svg>

<div class="panel-subtitle">Menampilkan 10 data per jam pertama beserta skala sumbu dan nilai tiap titik.</div>

</div>

<div class="panel" id="traffic">

<h3>Data Downloads</h3>

<div class="panel-subtitle">Unduh hasil pengolahan data pipeline</div>

<div class="dl-box blue">
<div class="dl-icon"><svg class="ic" aria-hidden="true"><use href="#i-cloud"/></svg></div>
<strong>Weather Dataset</strong>
<p>Data cuaca Surabaya yang telah dibersihkan.</p>
<a class="btn" href="surabaya_weather_latest.csv" download><svg class="ic" aria-hidden="true"><use href="#i-download"/></svg>Unduh CSV</a>
</div>

<div class="dl-box green">
<div class="dl-icon"><svg class="ic" aria-hidden="true"><use href="#i-activity"/></svg></div>
<strong>Apache Traffic Dataset</strong>
<p>Data aktivitas akses web server Apache.</p>
$TRAFFIC_BUTTON
</div>

</div>

</section>

<section class="table-panel">

<h3>Weather Data Preview</h3>

<div class="panel-subtitle">Pratinjau 10 data cuaca pertama</div>

<div class="table-wrap">
<table>
<thead>
<tr>
<th>Waktu</th>
<th>Suhu</th>
<th>Kelembapan</th>
<th>Kecepatan Angin</th>
</tr>
</thead>
<tbody>
$TABLE_ROWS
</tbody>
</table>
</div>

</section>

<footer class="footer">
WSOJ Automated Data Pipeline &nbsp; | &nbsp; Self-Hosted Data Portal
</footer>

</main>

</div>

<script>
window.CHART_DATA = {
    labels: [$CHART_LABELS],
    temperature: { title: "Temperature Overview", unit: "°C", color: "var(--primary)", points: "$CHART_POINTS", values: [$CHART_TEMP_VALS] },
    humidity: { title: "Humidity Overview", unit: "%", color: "var(--primary)", points: "$CHART_HUMIDITY_POINTS", values: [$CHART_HUM_VALS] },
    wind: { title: "Wind Speed Overview", unit: " km/h", color: "var(--primary)", points: "$CHART_WIND_POINTS", values: [$CHART_WIND_VALS] }
};
</script>
<script src="app.js"></script>

</body>
</html>
HTMLEOF

echo "[OK] Dashboard Light Mode berhasil dibuat di $WEB_DIR/index.html" | tee -a "$LOG_FILE"
