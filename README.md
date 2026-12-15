# Tugas WSOJ - Automated Data Pipeline

## Deskripsi Proyek

Proyek ini merupakan implementasi *automated data pipeline* dalam kegiatan mini project WSOJ. Pipeline digunakan untuk mengambil data, melakukan transformasi data, memantau proses, melakukan backup, dan menghasilkan output web.

## Struktur Repository

```text
tugas-wsoj/
├── .github/
│   └── workflows/
│       └── ci.yml
├── scripts/
│   ├── ingest.sh
│   ├── transform.sh
│   ├── 03_backup_monitor.sh
│   ├── 04_generate_web.sh
│   └── run_pipeline.sh
└── README.md
/opt/pipeline/                     
└── .git/
    └── hooks/
        └── post-merge  
```

## Fungsi Script

| Script | Fungsi |
|---|---|
| `ingest.sh` | Mengambil dan menyiapkan data. |
| `transform.sh` | Melakukan transformasi data. |
| `03_backup_monitor.sh` | Menjalankan proses monitoring dan backup. |
| `04_generate_web.sh` | Menghasilkan output web. |
| `run_pipeline.sh` | Menjalankan rangkaian proses pipeline secara berurutan. |

## Urutan Proses Pipeline

Pipeline dijalankan melalui beberapa tahapan berikut:

1. **Ingest:** mengambil dan menyiapkan data.
2. **Transform:** mengolah data sesuai kebutuhan.
3. **Monitoring dan Backup:** memantau proses serta melakukan backup.
4. **Generate Web:** menghasilkan output web dari data yang telah diproses.
  
## Otomatisasi dan Keamanan

- **User khusus:** pipeline berjalan sebagai `pipeline_user` (anggota grup `adm` agar bisa membaca log Apache) dari folder `/opt/pipeline`.
- **Hak akses:** folder utama `750` dan semua script `700`, sehingga hanya `pipeline_user` yang bisa menjalankannya.
- **Backup via SSH key:** `pipeline_user` memakai kunci `ed25519` untuk masuk ke `backup_user` tanpa password.
- **Penjadwalan:** `cron` milik `pipeline_user` menjalankan pipeline otomatis setiap hari pukul 06.00, dan hasilnya dicatat di `/opt/pipeline/logs/cron.log`.

## Web Server Apache2

Dashboard disajikan dari `/var/www/pipeline` (pemilik `pipeline_user:www-data`, izin `755`) melalui VirtualHost `pipeline.conf` di port 80. Situs bawaan (`000-default.conf`) dinonaktifkan, dan konfigurasi diperiksa dengan `apache2ctl configtest` sebelum Apache di-reload.

Dashboard menampilkan ringkasan suhu, status pipeline, pratinjau data terbaru, dan tombol unduh dataset CSV.

## Git Hook (Auto-Deploy)

Auto-deploy memakai hook **`post-merge`** di `/opt/pipeline/.git/hooks/post-merge` (milik `pipeline_user` dan sudah diberi izin eksekusi). Setiap kali `git pull` selesai di server, hook ini:

1. Memeriksa branch yang sedang aktif.
2. Jika branch-nya `main`, mengatur izin script menjadi `700`.
3. Menjalankan ulang `run_pipeline.sh` agar data dan dashboard langsung diperbarui.

Dengan begitu, setiap pembaruan di `main` otomatis diterapkan ke server tanpa perlu menjalankan pipeline secara manual.

## Continuous Integration (CI)

Workflow `.github/workflows/ci.yml` berjalan saat ada *push* ke branch `main` atau `devops`, dan saat ada *Pull Request* menuju `main`. Langkah pemeriksaannya:

1. Checkout repository.
2. Menampilkan struktur repository.
3. Memeriksa sintaks semua script Bash di folder `scripts/`.

Hasil pemeriksaan bisa dilihat di tab **Actions** pada repository GitHub.

## Deploy ke GitHub Pages

Workflow `.github/workflows/pages.yml` menjalankan tahap ingest, transform, dan generate web di GitHub Actions, lalu mempublikasikan dashboard ke GitHub Pages. Workflow ini berjalan saat *push* ke `main`, setiap hari pukul 23.00 UTC, atau secara manual.

## Rilis

| Tag | Keterangan |
|---|---|
| `v1.0.0` | Rilis perdana sistem pipeline (hasil gabungan Data Engineer dan SysAdmin). |
| `v1.0.1` | Pembaruan setelah penambahan CI dan dokumentasi. |

## Output yang Dihasilkan

| File | Lokasi |
|---|---|
| `weather_raw.json`, `apache_access.log` | `data/raw/<tanggal>/` |
| `surabaya_weather_clean.csv`, `apache_traffic_clean.csv`, `weather_summary.txt` | `data/clean/<tanggal>/` |
| `pipeline.log`, `resource.log`, `cron.log` | `logs/` |
| Dashboard (`index.html`, `style.css`, CSV terbaru) | `/var/www/pipeline/` |
| Cadangan dataset bersih | `~/backup_pipeline/` milik `backup_user` |

## Tools yang Digunakan
Bash, `curl`, `jq`, `awk`, `rsync`, SSH, `cron`, Apache2, Git, GitHub Actions.
