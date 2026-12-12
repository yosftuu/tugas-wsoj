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

## Continuous Integration (CI)

Repository ini menggunakan GitHub Actions untuk menjalankan pemeriksaan otomatis ketika terjadi *push* ke branch `main` atau `devops`, serta ketika terdapat *Pull Request* menuju branch `main`.

Pemeriksaan yang dilakukan meliputi:

- Checkout repository.
- Menampilkan struktur repository.
- Memeriksa sintaks script Bash menggunakan perintah `bash -n scripts/*.sh`.

## Hasil Pemeriksaan

GitHub Actions berhasil menjalankan pemeriksaan otomatis terhadap struktur repository dan sintaks script Bash. Hasil pemeriksaan dapat dilihat melalui tab **Actions** pada repository GitHub.

