# WellTrack

Aplikasi pelacak dan manajemen kesehatan pribadi berbasis web (*Personal Health & Habit Tracker*) dengan pendekatan *mobile-first*. WellTrack membantu pengguna mencatat tiga pilar kebiasaan sehat harian—aktivitas fisik, konsumsi air, dan pola tidur—serta memantau progres melalui grafik tren, target kesehatan, pengingat, dan sistem gamifikasi.

> **Catatan:** WellTrack bukan alat diagnosis medis dan tidak menggantikan konsultasi tenaga kesehatan.

---

## Fitur Utama

1. **Manajemen Akun & Autentikasi**
   - Registrasi, login, logout, pembaruan profil (nama tampilan dan avatar preset), serta ubah kata sandi.
   - Autentikasi *stateless* berbasis JWT (HS256) dengan *hashing* kata sandi menggunakan Bcrypt dan isolasi data per pengguna.

2. **Pencatatan Kebiasaan Kesehatan**
   - **Aktivitas Fisik**: mencatat jenis olahraga, tanggal, durasi (menit), intensitas (`rendah`, `sedang`, `tinggi`), dan catatan.
   - **Konsumsi Air**: mencatat asupan cairan dalam satuan `ml`, `l`, atau `gelas` (1 gelas = 250 ml) beserta perhitungan total konsumsi harian otomatis.
   - **Pola Tidur**: mencatat jam mulai tidur, jam bangun, dan kualitas tidur (`buruk`, `cukup`, `baik`) dengan perhitungan durasi otomatis (termasuk tidur melewati tengah malam) dan validasi anti-tumpang tindih.
   - **Quick Log Modal**: pencatatan cepat dari halaman mana pun tanpa berpindah halaman.

3. **Dasbor & Riwayat Terpadu**
   - Ringkasan harian (aktivitas hari ini, total air, tidur terakhir, target aktif, poin, *streak*, dan lencana terbaru).
   - Riwayat gabungan dengan filter kategori, rentang tanggal, paginasi, serta fitur ubah dan hapus catatan.

4. **Analitik & Grafik Perkembangan**
   - Visualisasi tren aktivitas fisik, konsumsi air, dan durasi tidur untuk periode harian, mingguan, dan bulanan.

5. **Target Kesehatan**
   - Katalog template target bawaan sistem (`target_templates`) serta pembuatan target manual.
   - Perhitungan progres secara *real-time* (0%–100%) dan pembaruan status target (`draft`, `aktif`, `selesai`, `dibatalkan`, `terlewat`).

6. **Pengingat & Notifikasi**
   - Pengelolaan jadwal pengingat untuk aktivitas fisik, air, tidur, dan target harian.
   - Mendukung notifikasi *in-app*, Notification API peramban, dan *Web Push* menggunakan VAPID (`pywebpush`) serta *Service Worker*.

7. **Gamifikasi**
   - Poin vitalitas (Air +5, Aktivitas +10, Tidur +10, periode target tercapai +20, target selesai penuh +100) dengan batas anti-spam maksimal 5 entri berpoin per kategori per hari.
   - Pelacakan *streak* harian berdasarkan zona waktu lokal serta koleksi lencana pencapaian (*badges*).

---

## Teknologi yang Digunakan

| Lapisan | Teknologi |
|---|---|
| Frontend | React 18, Vite 5, Tailwind CSS 3, React Router v6, Axios, Recharts, Lucide React |
| Backend | Python 3.12, FastAPI, SQLAlchemy 2.0, Pydantic v2, PyJWT, Bcrypt, PyWebPush, Alembic |
| Basis Data | PostgreSQL 15+ (Neon Serverless) |
| Pengujian | Pytest, HTTPX, Playwright, Node Test Runner |
| Deployment | Render (Backend), Vercel (Frontend), Neon (Database) |

---

## Struktur Proyek

```text
WellTrack/
├── backend/
│   ├── alembic/              # Konfigurasi migrasi skema
│   ├── app/
│   │   ├── api/v1/endpoints/ # Router REST API (/api/v1)
│   │   ├── core/             # Konfigurasi, database, security, dependencies, scheduler, timeutils
│   │   ├── crud/             # Logika bisnis dan query database
│   │   ├── models/           # Model ORM SQLAlchemy (10 entitas)
│   │   └── schemas/          # Skema validasi dan serialisasi Pydantic
│   ├── scripts/              # Script create_tables, seed, dan smoke_test
│   ├── tests/                # Unit test Pytest dan isolation check
│   ├── .env.example
│   ├── requirements.txt
│   └── requirements-dev.txt
├── frontend/
│   ├── public/               # Aset statis dan Service Worker (sw.js)
│   ├── src/
│   │   ├── components/       # Komponen layout, auth, common, dan modals
│   │   ├── context/          # AuthContext dan ToastContext
│   │   ├── pages/            # Halaman utama aplikasi (7 rute)
│   │   ├── services/         # Klien HTTP Axios (api.js)
│   │   └── utils/            # Konstanta, dateUtils, errorParser, webPush
│   ├── tests/                # Pengujian utilitas frontend
│   ├── .env.example
│   ├── package.json
│   └── vercel.json
└── render.yaml               # Konfigurasi deployment backend Render
```

---

## Menjalankan Secara Lokal

### Prasyarat
- Python 3.10+ (disarankan 3.12)
- Node.js 18+ dan npm
- Database PostgreSQL (misalnya Neon)

### 1. Menjalankan Backend (`backend/`)

```bash
cd backend
python -m venv .venv

# Windows (PowerShell)
.venv\Scripts\Activate.ps1
# macOS / Linux
source .venv/bin/activate

pip install -r requirements-dev.txt
```

Salin `.env.example` menjadi `.env`, lalu sesuaikan nilainya (`DATABASE_URL`, `SECRET_KEY`, dan kunci VAPID jika mengaktifkan Web Push):

```bash
cp .env.example .env
```

Inisialisasi tabel, isi data awal (template target dan badge), lalu jalankan server:

```bash
python -m scripts.create_tables
python -m scripts.seed
uvicorn app.main:app --reload
```

Dokumentasi API interaktif (Swagger UI) dapat diakses melalui `http://127.0.0.1:8000/docs`.

### 2. Menjalankan Frontend (`frontend/`)

Buka terminal baru pada direktori root proyek:

```bash
cd frontend
npm install
cp .env.example .env
npm run dev
```

Aplikasi frontend berjalan pada `http://localhost:5173`.

---

## Pengujian

### Backend

```bash
cd backend
pytest tests -v
```

### Frontend

```bash
cd frontend
npm test
```

---

## Deployment

- **Backend**: Dikonfigurasi melalui `render.yaml` (`rootDir: backend`, `uvicorn app.main:app --host 0.0.0.0 --port $PORT`, *health check* `/health`).
- **Frontend**: Dikonfigurasi untuk SPA *routing* melalui `frontend/vercel.json` (`npm run build` menghasilkan `dist/`). Pastikan `VITE_API_BASE_URL` diisi dengan URL `/api/v1` backend produksi dan `CORS_ORIGINS` pada backend menyertakan domain frontend.

---

## Tim Pengembang (Kelompok 10)

Program Studi Sistem Informasi, Fakultas Matematika dan Ilmu Pengetahuan Alam, Universitas Hasanuddin (2026):

- Andi Eryn Nur Alisya (H071241066)
- Andi Fa'athir Eka Saputra A.A. (H071241072)
- Hanifah Atthahira Basir (H071241080)
- Muhammad Alif Sakti (H071241018)
- Suci Sri Aulia (H071241067)
