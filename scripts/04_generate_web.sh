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
    TRAFFIC_BUTTON='<a class="btn btn-green" href="apache_traffic_latest.csv" download><span>↓</span> Unduh Data Traffic Apache</a>'
else
    TRAFFIC_BUTTON='<span class="btn btn-disabled">Data Traffic Belum Tersedia</span>'
fi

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
        x = 25 + (i - 1) * 48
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
        x = 25 + (i - 1) * 48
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
        x = 25 + (i - 1) * 48
        y = 115 - ((value[i] - min) / range) * 85
        printf "%.1f,%.1f ", x, y
    }
}')
cat << 'CSSEOF' > "$WEB_DIR/style.css"
* {
    box-sizing: border-box;
}

body {
    margin: 0;
    font-family: Inter, "Segoe UI", Arial, sans-serif;
    background: #f5f7fb;
    color: #202b3c;
}

.layout {
    display: flex;
    min-height: 100vh;
}

/* SIDEBAR */
.sidebar {
    width: 245px;
    background: #ffffff;
    border-right: 1px solid #e8edf4;
    padding: 28px 20px;
    flex-shrink: 0;
}

.brand {
    display: flex;
    align-items: center;
    gap: 12px;
    font-size: 21px;
    font-weight: 750;
    margin-bottom: 45px;
    color: #202b3c;
}

.brand-icon {
    width: 42px;
    height: 42px;
    display: grid;
    place-items: center;
    border-radius: 13px;
    background: #5d87ff;
    color: white;
    font-size: 23px;
}

.nav-title {
    color: #9aa6b8;
    font-size: 11px;
    font-weight: 800;
    letter-spacing: 1.2px;
    margin: 25px 0 12px;
}

.nav-item {
    display: block;
    padding: 13px 14px;
    margin-bottom: 7px;
    border-radius: 10px;
    color: #68778c;
    text-decoration: none;
    font-size: 14px;
    font-weight: 550;
    transition: all 0.25s ease;
}

.nav-item:hover {
    background: #edf3ff;
    color: #5d87ff;
    transform: translateX(4px);
}

.nav-item.active {
    background: linear-gradient(110deg, #5d87ff, #4771e8);
    color: white;
    font-weight: 650;
    box-shadow: 0 4px 12px rgba(93, 135, 255, 0.22);
}

body.dark-mode .nav-item:hover {
    background: #374151;
    color: #93b4ff;
}


/* MAIN CONTENT */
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
    padding-bottom: 18px;
    gap: 15px;
    border-bottom: 1px solid #e9eef5;
}

body.dark-mode .topbar {
    border-bottom-color: #374151;
}

.topbar h1 {
    font-size: 27px;
    font-weight: 750;
    letter-spacing: -0.7px;
    color: #1e293b;
    margin: 0;
    line-height: 1.3;
}

body.dark-mode .topbar h1 {
    color: #f1f5f9;
}

.topbar p {
    color: #8793a5;
    margin: 8px 0 0;
    font-size: 13px;
    line-height: 1.6;
    font-weight: 450;
}

body.dark-mode .topbar p {
    color: #9ca3af;
}

.status {
    background: #e8f8ef;
    color: #15945b;
    padding: 9px 15px;
    border-radius: 30px;
    font-size: 12px;
    font-weight: 750;
}

/* WELCOME */
.welcome {
    background: linear-gradient(120deg, #e4edff, #f2f6ff, #e8f3ff);
    border: 1px solid #e0eaff;
    border-radius: 18px;
    padding: 27px 30px;
    margin-bottom: 28px;
    display: flex;
    justify-content: space-between;
    align-items: center;
    box-shadow: 0 5px 18px rgba(70, 110, 190, 0.07);
    transition: all 0.25s ease;
}

.welcome:hover {
    transform: translateY(-2px);
    box-shadow: 0 9px 22px rgba(70, 110, 190, 0.11);
}

/* DARK MODE WELCOME */
body.dark-mode .welcome {
    background: linear-gradient(120deg, #263750, #293b55, #263448);
    border-color: #374b68;
    box-shadow: 0 5px 18px rgba(0, 0, 0, 0.15);
}

.welcome h2 {
    margin: 0 0 8px;
    font-size: 20px;
}

.welcome p {
    color: #71819a;
    margin: 0;
    font-size: 13px;
}

/* STATISTICS */
.cards {
    display: grid;
    grid-template-columns: repeat(4, minmax(0, 1fr));
    gap: 18px;
    margin-bottom: 23px;
}

.card {
    background: #ffffff;
    border: 1px solid #edf0f5;
    border-radius: 16px;
    padding: 23px;
    box-shadow: 0 4px 15px rgba(30, 50, 80, 0.045);
    transition: transform 0.25s ease, box-shadow 0.25s ease;
}

.card:hover {
    transform: translateY(-5px);
    box-shadow: 0 10px 25px rgba(30, 50, 80, 0.09);
}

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

.blue { background: #edf3ff; color: #5d87ff; }
.orange { background: #fff3e8; color: #f59e0b; }
.cyan { background: #e8faff; color: #06a6c8; }
.green { background: #e9f9f1; color: #16a36a; }

.card-label {
    color: #8793a5;
    font-size: 13px;
}

.card-value {
    font-size: 25px;
    font-weight: 750;
    margin-top: 7px;
    color: #202b3c;
}

/* PANELS */
.panels {
    display: grid;
    grid-template-columns: 1.7fr 1fr;
    gap: 20px;
    margin-bottom: 23px;
}

.panel {
    background: #ffffff;
    border: 1px solid #edf0f5;
    border-radius: 16px;
    padding: 25px;
    box-shadow: 0 4px 15px rgba(30, 50, 80, 0.045);
    min-width: 0;
    transition: box-shadow 0.25s ease, transform 0.25s ease;
}

.panel:hover {
    transform: translateY(-3px);
    box-shadow: 0 10px 25px rgba(30, 50, 80, 0.08);
}

.panel h3 {
    font-size: 17px;
    margin: 0 0 7px;
}

.panel-subtitle {
    font-size: 12px;
    color: #94a0b1;
    margin-bottom: 20px;
}

.chart {
    width: 100%;
    height: auto;
    overflow: visible;
}

.chart-grid {
    stroke: #edf0f5;
    stroke-width: 1;
    stroke-dasharray: 4 5;
}

.chart-line {
    fill: none;
    stroke: #5d87ff;
    stroke-width: 3;
    stroke-linecap: round;
    stroke-linejoin: round;
}

.chart-controls {
    display: flex;
    flex-wrap: wrap;
    gap: 8px;
    margin: 14px 0;
}

.chart-btn {
    padding: 9px 16px;
    border: 1px solid #dbe3f0;
    border-radius: 10px;
    background: #ffffff;
    color: #475569;
    cursor: pointer;
    font-size: 12px;
    font-weight: 600;
    transition: all 0.25s ease;
}

.chart-btn:hover {
    background: #edf3ff;
    color: #5d87ff;
    border-color: #5d87ff;
    transform: translateY(-2px);
}
.chart-btn.active {
    background: linear-gradient(110deg, #5d87ff, #4771e8);
    color: #ffffff;
    border-color: #5d87ff;
    box-shadow: 0 4px 10px rgba(93, 135, 255, 0.2);
}

/* DARK MODE TOMBOL GRAFIK */
body.dark-mode .chart-btn {
    background: #374151;
    color: #d1d5db;
    border-color: #4b5563;
}

body.dark-mode .chart-btn.active {
    background: #4771e8;
    color: white;
}

.chart-area {
    fill: url(#chartFill);
}

/* DATA TABLE */
.table-panel {
    background: white;
    border: 1px solid #edf0f5;
    border-radius: 13px;
    padding: 23px;
    overflow: hidden;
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
    border-collapse: separate;
    border-spacing: 0;
    margin-top: 17px;
    min-width: 550px;
}

th {
    background: #f1f5fb;
    color: #64748b;
    font-size: 12px;
    font-weight: 700;
    text-align: left;
    padding: 15px;
    border-bottom: 1px solid #e2e8f0;
}

td {
    padding: 15px;
    border-bottom: 1px solid #edf0f5;
    font-size: 13px;
    color: #536176;
    transition: background 0.2s ease;
}

tbody tr:nth-child(even) {
    background: #f9fbff;
}

tbody tr:hover {
    background: #edf3ff;
}

tr:last-child td {
    border-bottom: none;
}

/* DARK MODE TABEL */
body.dark-mode th {
    background: #293548;
    color: #cbd5e1;
    border-bottom-color: #3b475a;
}

body.dark-mode td {
    color: #cbd5e1;
    border-bottom-color: #374151;
}

body.dark-mode tbody tr:nth-child(even) {
    background: #202b3b;
}

body.dark-mode tbody tr:hover {
    background: #303e53;
}

/* DOWNLOAD BUTTONS */
.actions {
    display: flex;
    flex-wrap: wrap;
    gap: 12px;
    margin: 20px 0;
}

.btn {
    display: inline-flex;
    align-items: center;
    gap: 9px;
    padding: 12px 19px;
    border-radius: 10px;
    background: linear-gradient(110deg, #5d87ff, #4771e8);
    color: white;
    text-decoration: none;
    font-size: 13px;
    font-weight: 650;
    box-shadow: 0 4px 12px rgba(93, 135, 255, 0.2);
    transition: all 0.25s ease;
}

.btn:hover {
    transform: translateY(-3px);
    box-shadow: 0 7px 18px rgba(93, 135, 255, 0.3);
}

.btn:active {
    transform: translateY(0);
}

.btn-green {
    background: #16a36a;
}

.btn-disabled {
    background: #e8edf4;
    color: #8793a5;
}

.footer {
    color: #9aa5b5;
    font-size: 11px;
    text-align: center;
    margin-top: 28px;
}

/* RESPONSIVE */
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
        display: none;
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

    .welcome {
        padding: 19px;
    }
}

@media (max-width: 400px) {
    .cards {
        grid-template-columns: 1fr;
    }
}


/* =========================
   DARK MODE
========================= */

body.dark-mode {
    background: #111827;
    color: #e5e7eb;
}

body.dark-mode .sidebar,
body.dark-mode .card,
body.dark-mode .panel,
body.dark-mode .table-panel {
    background: #1f2937;
    border-color: #374151;
    color: #e5e7eb;
}

body.dark-mode .card:hover {
    box-shadow: 0 10px 25px rgba(0, 0, 0, 0.25);
}

body.dark-mode .brand,
body.dark-mode .topbar h1,
body.dark-mode .card-value,
body.dark-mode .panel h3,
body.dark-mode .table-panel h3 {
    color: #f9fafb;
}

body.dark-mode .topbar p,
body.dark-mode .card-label,
body.dark-mode .panel-subtitle {
    color: #9ca3af;
}

body.dark-mode .welcome {
    background: linear-gradient(110deg, #263750, #1e293b);
    color: #f9fafb;
}

body.dark-mode .status {
    background: #064e3b;
    color: #6ee7b7;
}

body.dark-mode table th {
    background: #374151;
    color: #e5e7eb;
}

body.dark-mode table td {
    border-color: #374151;
    color: #d1d5db;
}

body.dark-mode table tr:hover {
    background: #273449;
}

body.dark-mode .nav-item {
    color: #d1d5db;
}

body.dark-mode .nav-item.active {
    background: #3b82f6;
    color: white;
}

body.dark-mode .footer {
    color: #9ca3af;
}

.theme-btn {
    border: 1px solid #d8deea;
    background: #ffffff;
    color: #263449;
    padding: 10px 15px;
    border-radius: 10px;
    cursor: pointer;
    font-size: 13px;
    font-weight: 650;
}

body.dark-mode .theme-btn {
    background: #374151;
    border-color: #4b5563;
    color: white;
}

CSSEOF

# Membuat halaman HTML dashboard
cat << HTMLEOF > "$WEB_DIR/index.html"
<!DOCTYPE html>
<html lang="id">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>WSOJ Weather & Traffic Analytics</title>
    <link rel="stylesheet" href="style.css">
</head>
<body>

<div class="layout">

    <aside class="sidebar">
        <div class="brand">
            <div class="brand-icon">☀</div>
            <span>WSOJ Portal</span>
        </div>

        <div class="nav-title">MAIN MENU</div>
        <a class="nav-item active" href="index.html">▦ &nbsp; Dashboard</a>
        <a class="nav-item" href="#weather">☁ &nbsp; Weather Data</a>
        <a class="nav-item" href="#traffic">▤ &nbsp; Traffic Data</a>

        <div class="nav-title">DATA MANAGEMENT</div>
        <a class="nav-item" href="surabaya_weather_latest.csv" download>↓ &nbsp; Weather CSV</a>
        <a class="nav-item" href="apache_traffic_latest.csv" download>↓ &nbsp; Traffic CSV</a>
    </aside>

    <main class="main">

        <header class="topbar">
           <div>
               <h1>Weather Analytics</h1>
               <p>Monitoring cuaca Surabaya dan aktivitas web server</p>
           </div>

           <div style="display:flex; align-items:center; gap:12px;">
              <button class="theme-btn" id="theme-toggle">
                 🌙 Dark Mode
              </button>
              <div class="status">● SYSTEM HEALTHY</div>
           </div>
        </header>

        <section class="welcome">
            <div>
                <h2>Welcome to WSOJ Dashboard 👋</h2>
                <p>Data monitoring yang diperbarui secara otomatis melalui pipeline.</p>
                <p style="margin-top:10px">Terakhir diperbarui: $UPDATED_AT</p>
            </div>
            <div style="font-size:45px">🌤️</div>
        </section>

        <section class="cards">

            <div class="card">
                <div class="card-top">
                    <span class="card-label">Total Data Cuaca</span>
                    <div class="card-icon blue">▤</div>
                </div>
                <div class="card-value">$TOTAL_REC</div>
                <div class="card-label">Total data per jam</div>
            </div>

            <div class="card">
                <div class="card-top">
                    <span class="card-label">Suhu Rata-rata</span>
                    <div class="card-icon orange">🌡</div>
                </div>
                <div class="card-value">$TEMP_MEAN</div>
                <div class="card-label">Temperatur rata-rata</div>
            </div>

            <div class="card">
                <div class="card-top">
                    <span class="card-label">Suhu Minimum</span>
                    <div class="card-icon cyan">❄</div>
                </div>
                <div class="card-value">$TEMP_MIN</div>
                <div class="card-label">Temperatur terendah</div>
            </div>

            <div class="card">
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

                <svg class="chart" viewBox="0 0 500 155" role="img" aria-label="Grafik suhu">
                    <defs>
                        <linearGradient id="chartFill" x1="0" y1="0" x2="0" y2="1">
                            <stop offset="0%" stop-color="#5d87ff" stop-opacity=".25"/>
                            <stop offset="100%" stop-color="#5d87ff" stop-opacity="0"/>
                        </linearGradient>
                    </defs>

                    <line class="chart-grid" x1="15" y1="25" x2="485" y2="25"/>
                    <line class="chart-grid" x1="15" y1="65" x2="485" y2="65"/>
                    <line class="chart-grid" x1="15" y1="105" x2="485" y2="105"/>
                    <line class="chart-grid" x1="15" y1="135" x2="485" y2="135"/>

                    <polygon id="chart-area" class="chart-area" points="25,135 $CHART_POINTS 457,135"/>
		    <polyline id="chart-line" class="chart-line" points="$CHART_POINTS"/>

                </svg>
                <div class="panel-subtitle">Sumbu grafik menunjukkan urutan data, bukan waktu perkiraan.</div>
            </div>

            <div class="panel" id="traffic">
                <h3>Data Downloads</h3>
                <div class="panel-subtitle">Unduh hasil pengolahan data pipeline</div>

                <div style="background:#edf3ff;padding:18px;border-radius:10px;margin-bottom:13px">
                    <div style="font-size:25px">🌦️</div>
                    <strong>Weather Dataset</strong>
                    <p style="font-size:12px;color:#748197">Data cuaca Surabaya yang telah dibersihkan.</p>
                    <a class="btn" href="surabaya_weather_latest.csv" download>↓ Unduh CSV</a>
                </div>

                <div style="background:#e9f9f1;padding:18px;border-radius:10px">
                    <div style="font-size:25px">📊</div>
                    <strong>Apache Traffic Dataset</strong>
                    <p style="font-size:12px;color:#748197">Data aktivitas akses web server Apache.</p>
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
// =========================
// DARK MODE TOGGLE
// =========================

const themeButton = document.getElementById("theme-toggle");
const savedTheme = localStorage.getItem("wsoj-theme");

// Memulihkan pilihan tema sebelumnya
if (savedTheme === "dark") {
    document.body.classList.add("dark-mode");
    themeButton.textContent = "☀️ Light Mode";
}

// Mengatur tombol Dark Mode
themeButton.addEventListener("click", function () {
    document.body.classList.toggle("dark-mode");

    const darkModeActive = document.body.classList.contains("dark-mode");

    if (darkModeActive) {
        themeButton.textContent = "☀️ Light Mode";
        localStorage.setItem("wsoj-theme", "dark");
    } else {
        themeButton.textContent = "🌙 Dark Mode";
        localStorage.setItem("wsoj-theme", "light");
    }
});

// =========================
// CHART DATA
// =========================

const chartData = {
    temperature: {
        title: "Temperature Overview",
        points: "$CHART_POINTS"
    },
    humidity: {
        title: "Humidity Overview",
        points: "$CHART_HUMIDITY_POINTS"
    },
    wind: {
        title: "Wind Speed Overview",
        points: "$CHART_WIND_POINTS"
    }
};

// =========================
// CHART INTERACTION
// =========================

const chartTitle = document.getElementById("chart-title");
const chartLine = document.getElementById("chart-line");
const chartArea = document.getElementById("chart-area");
const chartButtons = document.querySelectorAll(".chart-btn");

chartButtons.forEach(button => {
    button.addEventListener("click", function () {
        const selected = this.dataset.chart;
        const data = chartData[selected];

        chartTitle.textContent = data.title;
        chartLine.setAttribute("points", data.points);
        chartArea.setAttribute(
            "points",
            "25,135 " + data.points + " 457,135"
        );

        chartButtons.forEach(btn => btn.classList.remove("active"));
        this.classList.add("active");
    });
});
</script>
</body>
</html>
HTMLEOF

echo "[OK] Dashboard Light Mode berhasil dibuat di $WEB_DIR/index.html" | tee -a "$LOG_FILE"
