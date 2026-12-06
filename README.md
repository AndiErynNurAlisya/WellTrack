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
   - Pengelolaan jadwal pengingat untuk aktivitas fisik, air, tidur, dan target harian dengan konversi otomatis antar zona waktu Indonesia saat disimpan dan ditampilkan.
   - Mendukung notifikasi *in-app*, Notification API peramban, dan *Web Push* menggunakan VAPID (`pywebpush`) serta *Service Worker* (`sw.js`).

7. **Gamifikasi**
   - Poin vitalitas (Air +5, Aktivitas +10, Tidur +10, periode target tercapai +20, target selesai penuh +100) dengan batas anti-spam maksimal 5 entri berpoin per kategori per hari.
   - Pelacakan *streak* harian berdasarkan zona waktu aktif (otomatis direset jika terlewat lebih dari 1 hari) serta koleksi lencana pencapaian (*badges*).

8. **Dukungan Tiga Zona Waktu Resmi Indonesia**
   - Mendukung **WIB (`Asia/Jakarta`)**, **WITA (`Asia/Makassar`)**, dan **WIT (`Asia/Jayapura`)** dengan deteksi awal otomatis serta pemilih zona waktu di header yang disinkronkan ke backend melalui header `X-Timezone`.

---

## Teknologi dan Daftar Library yang Digunakan

| Lapisan | Teknologi |
|---|---|
| Frontend | React 18, Vite 5, Tailwind CSS 3, React Router v6, Axios, Recharts, Lucide React |
| Backend | Python 3.11 / 3.12, FastAPI, Uvicorn, SQLAlchemy 2.0, Pydantic v2, PyJWT, Bcrypt, PyWebPush |
| Basis Data | PostgreSQL 15+ (Neon Serverless) |
| Pengujian | Pytest, HTTPX, Playwright (`pytest-playwright`), Requests, Node.js Test Runner |
| Deployment | Railway (Backend), Vercel (Frontend), Neon (Database) |

### Daftar Pustaka (*Libraries*)

- **Backend Produksi (`backend/requirements.txt`):** `fastapi>=0.115`, `uvicorn[standard]>=0.30`, `sqlalchemy>=2.0`, `psycopg[binary]>=3.2`, `pydantic>=2.7`, `pydantic-settings>=2.3`, `email-validator>=2.1`, `PyJWT>=2.8`, `bcrypt>=4.1`, `alembic>=1.13`, `tzdata`, `pywebpush>=2.0.0`.
- **Backend Pengujian (`backend/requirements-dev.txt` & skrip API):** `pytest>=8.0`, `httpx>=0.27`, `pytest-playwright>=0.5.0`, serta `requests` (untuk `run_api_test.py`).
- **Frontend (`frontend/package.json`):** `react` (`^18.3.1`), `react-dom` (`^18.3.1`), `react-router-dom` (`^6.27.0`), `axios` (`^1.7.7`), `recharts` (`^2.13.3`), `lucide-react` (`^0.454.0`), `vite` (`^5.4.10`), `@vitejs/plugin-react` (`^4.3.3`), `tailwindcss` (`^3.4.14`), `postcss` (`^8.4.47`), `autoprefixer` (`^10.4.20`).

---

## Struktur Proyek

```text
WellTrack/
├── backend/
│   ├── alembic/              # Konfigurasi evolusi skema lanjutan
│   ├── app/
│   │   ├── api/v1/endpoints/ # Router REST API (/api/v1)
│   │   ├── core/             # Konfigurasi, database, security, dependencies, scheduler, timeutils
│   │   ├── crud/             # Logika bisnis dan query database
│   │   ├── models/           # Model ORM SQLAlchemy (10 entitas)
│   │   └── schemas/          # Skema validasi dan serialisasi Pydantic
│   ├── scripts/              # Script create_tables, seed, dan smoke_test
│   ├── tests/                # Unit test Pytest, test_e2e_playwright, dan isolation_check.sh
│   ├── .env.example
│   ├── requirements.txt
│   ├── requirements-dev.txt
│   ├── run_api_test.py       # Suite pengujian integrasi seluruh endpoint API (59 kasus uji)
│   └── run_e2e.py            # Skrip demo otomatis E2E Playwright (slow-motion)
├── frontend/
│   ├── public/               # Aset statis dan Service Worker (sw.js)
│   ├── src/
│   │   ├── components/       # Komponen layout, auth, common, dan modals
│   │   ├── context/          # AuthContext dan ToastContext
│   │   ├── pages/            # Halaman utama aplikasi (7 rute)
│   │   ├── services/         # Klien HTTP Axios (api.js)
│   │   └── utils/            # Konstanta, dateUtils, errorParser, webPush
│   ├── tests/                # Pengujian unit utilitas frontend (timezone.test.js)
│   ├── .env.example
│   ├── package.json
│   └── vercel.json           # Konfigurasi SPA routing Vercel
├── dump.sql                  # Ekspor struktur 10 tabel & data dummy pengujian PostgreSQL
└── render.yaml               # Cetak biru konfigurasi deployment alternatif (Render)
```

---

## Menjalankan Secara Lokal

### Prasyarat
- Python 3.10+ (disarankan 3.11 / 3.12)
- Node.js 18+ dan npm
- Database PostgreSQL (lokal atau Neon Serverless)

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

Inisialisasi 10 tabel dan isi data awal (7 *template* target dan 6 *badge*), lalu jalankan server:

```bash
python -m scripts.create_tables
python -m scripts.seed
uvicorn app.main:app --reload
```

> **Alternatif Data Dummy (`dump.sql`):** Jika ingin langsung mengisi database lokal dengan struktur 10 tabel beserta data *dummy* pengujian, impor berkas `dump.sql` pada root repositori ke database PostgreSQL kosong:
> ```bash
> psql -U postgres -d <nama_database> -f dump.sql
> ```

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

### 1. Unit Testing Backend (Tanpa Menyalakan Server)

```bash
cd backend
pytest tests --ignore=tests/test_e2e_playwright.py --ignore=tests/test_errors.py -v
pytest tests/test_errors.py -v
```

### 2. Integration & Isolation Test API *(Server Backend Harus Aktif di `127.0.0.1:8000`)*

```bash
cd backend
python run_api_test.py
bash tests/isolation_check.sh
```

### 3. End-to-End (E2E) Testing Playwright *(Server Backend & Frontend Harus Aktif)*

```bash
cd backend
playwright install chromium
pytest tests/test_e2e_playwright.py -v --headed
# Atau mode demo presentasi (slow-motion):
python run_e2e.py
```

### 4. Unit Testing Frontend

```bash
cd frontend
npm test
```

---

## Deployment (Lingkungan Produksi Daring)

| Komponen | Platform | Tautan Akses | Keterangan |
|---|---|---|---|
| Aplikasi Web (Frontend) | Vercel | `https://well-track-six.vercel.app` | SPA React + Vite (HTTPS) |
| Layanan API (Backend) | Railway | `https://welltrack-api-production-3f059ac3.up.railway.app` | FastAPI REST API (`/api/v1`) & Web Push Scheduler |
| Dokumentasi API (Swagger) | Railway | `https://welltrack-api-production-3f059ac3.up.railway.app/docs` | Dokumentasi interaktif OpenAPI |
| Pemeriksaan Kesehatan DB | Railway + Neon | `https://welltrack-api-production-3f059ac3.up.railway.app/health/db` | Verifikasi koneksi backend ke PostgreSQL Neon |
| Basis Data Produksi | Neon PostgreSQL | *Dikelola privat via `DATABASE_URL`* | Database `welltrack_prod` (region Singapura `ap-southeast-1`) |

- **Backend (Railway):** Dideploy dari direktori `/backend` (*builder* `Railpack Default`) dengan perintah awal `uvicorn app.main:app --host 0.0.0.0 --port ${PORT:-8000}` dan *health check* `/health`. Variabel `DATABASE_URL`, `SECRET_KEY`, `CORS_ORIGINS`, `APP_TIMEZONE=Asia/Makassar`, `DEBUG=false`, serta kunci VAPID diatur pada tab *Variables* Railway. (`render.yaml` tetap tersedia di root repo sebagai konfigurasi cadangan.)
- **Frontend (Vercel):** Dideploy dari direktori `frontend` menggunakan *build* Vite (`npm run build` → `dist/`) dan konfigurasi SPA *routing* pada `frontend/vercel.json`, dengan variabel `VITE_API_BASE_URL` mengarah ke URL `/api/v1` backend Railway dan `VITE_APP_TIMEZONE=Asia/Makassar`.

---

## Tim Pengembang (Kelompok 10)

Program Studi Sistem Informasi, Fakultas Matematika dan Ilmu Pengetahuan Alam, Universitas Hasanuddin (2026):

- Andi Eryn Nur Alisya (H071241066)
- Andi Fa'athir Eka Saputra A.A. (H071241072)
- Hanifah Atthahira Basir (H071241080)
- Muhammad Alif Sakti (H071241018)
- Suci Sri Aulia (H071241067)
