"""Script Automated API Testing Komprehensif untuk Seluruh Endpoint WellTrack Backend.

Menguji 100% seluruh endpoint REST API (35 Endpoint):
1. System Health: /health, /health/db
2. Autentikasi: /register, /login, /change-password, /logout, JWT Bearer
3. Profil Pengguna: GET /users/me, PATCH /users/me
4. Pencatatan Air: POST, GET, GET /daily-total, GET /{id}, PATCH /{id}, DELETE /{id}
5. Pencatatan Tidur: POST, GET, GET /{id}, PATCH /{id}, DELETE /{id}
6. Pencatatan Aktivitas: POST, GET, GET /{id}, PATCH /{id}, DELETE /{id}
7. Target Kesehatan: GET /templates, POST /from-template, POST manual, GET list, GET /{id}, PATCH /{id}, POST /{id}/cancel, DELETE /{id}
8. Pengingat & Web Push: GET /vapid-public-key, POST, GET list, GET /{id}, PATCH /{id}, POST /{id}/toggle, DELETE /{id}, POST /subscribe, POST /test-push, POST /unsubscribe
9. Dashboard & Riwayat: GET /dashboard, GET /history
10. Gamifikasi & Lencana: GET /gamification/summary, GET /gamification/badges
11. Grafik & Agregasi: GET /charts (harian & mingguan)
12. Keamanan & Isolasi Data Antar-Pengguna (User A vs User B)
13. Validasi Error Bahasa Indonesia (HTTP 422)
14. Dukungan 3 Zona Waktu Indonesia: WIB, WITA, WIT via Header X-Timezone

Cara menjalankan:
    cd backend
    .\\.venv\\Scripts\\python.exe run_api_test.py
"""

import argparse
import sys
import time
from datetime import date, datetime
import requests

GREEN = "\033[92m"
RED = "\033[91m"
YELLOW = "\033[93m"
CYAN = "\033[96m"
BOLD = "\033[1m"
RESET = "\033[0m"


class FullAPITester:
    def __init__(self, base_url: str):
        self.base_url = base_url.rstrip("/")
        if "/api/v1" in self.base_url:
            self.root_url = self.base_url.replace("/api/v1", "")
        else:
            self.root_url = self.base_url

        self.passed = 0
        self.failed = 0
        self.session = requests.Session()
        self.session.headers.update({"Content-Type": "application/json"})
        self.timestamp = int(time.time())
        self.today_str = date.today().isoformat()

        # State pengguna & ID data uji
        self.email_a = f"api_test_{self.timestamp}@welltrack.id"
        self.password_a = "Password123!"
        self.token_a = None
        self.user_a_id = None
        self.token_b = None

        # Data IDs
        self.water_id = None
        self.sleep_id = None
        self.act_id = None
        self.target_manual_id = None
        self.target_tpl_id = None
        self.reminder_id = None
        self.push_endpoint = f"https://fcm.googleapis.com/fcm/send/test_{self.timestamp}"

    def assert_test(self, name: str, condition: bool, detail: str = ""):
        if condition:
            self.passed += 1
            print(f"  {GREEN}[PASS]{RESET} {name}")
        else:
            self.failed += 1
            print(f"  {RED}[FAIL]{RESET} {name} -> {YELLOW}{detail}{RESET}")

    def _auth_headers(self, token: str) -> dict:
        return {"Authorization": f"Bearer {token}", "Content-Type": "application/json"}

    def run_all(self):
        start_time = time.time()
        print(f"\n{BOLD}{CYAN}===================================================================={RESET}")
        print(f"{BOLD}{CYAN}      WELLTRACK COMPREHENSIVE API TEST SUITE (100% ENDPOINTS)      {RESET}")
        print(f"{BOLD}{CYAN}===================================================================={RESET}")
        print(f"Target Base URL: {BOLD}{self.base_url}{RESET}")
        print(f"Waktu Uji      : {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}\n")

        # 0. Pre-flight check
        if not self.test_server_online():
            return

        self.test_group_health()
        self.test_group_auth_and_account()
        self.test_group_users_me()
        self.test_group_water_crud()
        self.test_group_sleep_crud()
        self.test_group_activity_crud()
        self.test_group_targets_crud()
        self.test_group_reminders_and_push()
        self.test_group_dashboard_history()
        self.test_group_gamification()
        self.test_group_charts()
        self.test_group_security_isolation()
        self.test_group_validation_errors()
        self.test_group_indonesian_timezones()

        elapsed = time.time() - start_time
        total = self.passed + self.failed

        print(f"\n{BOLD}{CYAN}===================================================================={RESET}")
        print(f"{BOLD}HASIL LENGKAP PENGUJIAN API WELLTRACK:{RESET}")
        print(f"  Total Pengujian : {BOLD}{total}{RESET}")
        print(f"  Lulus (PASS)    : {GREEN}{BOLD}{self.passed}{RESET}")
        print(f"  Gagal (FAIL)    : {RED}{BOLD}{self.failed}{RESET}")
        print(f"  Durasi          : {elapsed:.2f} detik")
        print(f"{BOLD}{CYAN}===================================================================={RESET}")

        if self.failed == 0:
            print(f"{GREEN}{BOLD}🎉 SELURUH ENDPOINT API TERUJI DAN BERJALAN 100% SEMPURNA!{RESET}\n")
        else:
            print(f"{RED}{BOLD}⚠️ ADA {self.failed} PENGUJIAN GAGAL. SILAKAN CEK DETAIL DI ATAS.{RESET}\n")

    def test_server_online(self) -> bool:
        try:
            r = requests.get(f"{self.root_url}/health", timeout=5)
            if r.status_code == 200:
                print(f"{GREEN}✓ Server backend terdeteksi aktif.{RESET}\n")
                return True
        except requests.exceptions.RequestException:
            pass

        print(f"{RED}{BOLD}❌ GAGAL MENGHUBUNGI SERVER BACKEND DI {self.root_url}{RESET}")
        print(f"{YELLOW}Jalankan server backend terlebih dahulu dengan perintah:{RESET}")
        print(f"  cd backend")
        print(f"  .\\.venv\\Scripts\\python.exe -m uvicorn app.main:app --reload\n")
        return False

    # 1. System Health
    def test_group_health(self):
        print(f"{BOLD}1. System Health & Database Connection (2 Endpoint){RESET}")
        r1 = requests.get(f"{self.root_url}/health", timeout=5)
        self.assert_test(
            "GET /health -> 200 OK",
            r1.status_code == 200 and r1.json().get("status") == "ok",
            f"Status: {r1.status_code}",
        )

        r2 = requests.get(f"{self.root_url}/health/db", timeout=10)
        self.assert_test(
            "GET /health/db -> 200 OK (PostgreSQL Neon terhubung)",
            r2.status_code == 200 and r2.json().get("status") == "ok",
            f"Status: {r2.status_code}",
        )

    # 2. Auth Endpoints
    def test_group_auth_and_account(self):
        print(f"\n{BOLD}2. Modul Autentikasi & Akun (4 Endpoint){RESET}")
        # Register
        payload_reg = {
            "name": f"Tester {self.timestamp}",
            "email": self.email_a,
            "password": self.password_a,
            "confirm_password": self.password_a,
        }
        r_reg = self.session.post(f"{self.base_url}/auth/register", json=payload_reg)
        self.assert_test(
            "POST /auth/register -> 201 Created",
            r_reg.status_code == 201,
            f"Status: {r_reg.status_code}, Response: {r_reg.text}",
        )

        # Login
        r_login = self.session.post(
            f"{self.base_url}/auth/login",
            json={"email": self.email_a, "password": self.password_a},
        )
        self.token_a = r_login.json().get("access_token")
        self.assert_test(
            "POST /auth/login -> 200 OK (JWT Access Token diterbitkan)",
            r_login.status_code == 200 and bool(self.token_a),
            f"Status: {r_login.status_code}",
        )

        # Change Password
        new_pass = "PasswordBaru123!"
        r_cp = requests.post(
            f"{self.base_url}/auth/change-password",
            json={
                "old_password": self.password_a,
                "new_password": new_pass,
                "confirm_new_password": new_pass,
            },
            headers=self._auth_headers(self.token_a),
        )
        self.assert_test(
            "POST /auth/change-password -> 200 OK (Ganti kata sandi berhasil)",
            r_cp.status_code == 200,
            f"Status: {r_cp.status_code}, Body: {r_cp.text}",
        )
        # Update pass state & login ulang
        self.password_a = new_pass
        r_relogin = self.session.post(
            f"{self.base_url}/auth/login",
            json={"email": self.email_a, "password": self.password_a},
        )
        self.token_a = r_relogin.json().get("access_token")

        # Logout
        r_logout = requests.post(
            f"{self.base_url}/auth/logout", headers=self._auth_headers(self.token_a)
        )
        self.assert_test(
            "POST /auth/logout -> 200 OK (Konfirmasi stateless logout)",
            r_logout.status_code == 200,
            f"Status: {r_logout.status_code}",
        )

    # 3. Profil Pengguna
    def test_group_users_me(self):
        print(f"\n{BOLD}3. Modul Profil Pengguna (2 Endpoint){RESET}")
        headers = self._auth_headers(self.token_a)

        r_me = requests.get(f"{self.base_url}/users/me", headers=headers)
        data = r_me.json() if r_me.status_code == 200 else {}
        self.user_a_id = data.get("id")
        self.assert_test(
            "GET /users/me -> 200 OK (Profil pengguna terautentikasi)",
            r_me.status_code == 200 and bool(self.user_a_id),
            f"Status: {r_me.status_code}",
        )

        r_patch = requests.patch(
            f"{self.base_url}/users/me",
            json={"name": "Nama Tester Update"},
            headers=headers,
        )
        self.assert_test(
            "PATCH /users/me -> 200 OK (Update profil berhasil)",
            r_patch.status_code == 200 and r_patch.json().get("name") == "Nama Tester Update",
            f"Status: {r_patch.status_code}",
        )

    # 4. Pencatatan Air (CRUD Lengkap)
    def test_group_water_crud(self):
        print(f"\n{BOLD}4. Modul Pencatatan Air Minum (6 Endpoint CRUD){RESET}")
        headers = self._auth_headers(self.token_a)

        # POST
        payload = {
            "log_date": self.today_str,
            "log_time": "08:00:00",
            "amount": 500,
            "unit": "ml",
            "notes": "Minum awal",
        }
        r_post = requests.post(f"{self.base_url}/water-logs", json=payload, headers=headers)
        res = r_post.json() if r_post.status_code == 201 else {}
        self.water_id = res.get("data", {}).get("id")
        self.assert_test(
            "POST /water-logs -> 201 Created (Tambah catatan air)",
            r_post.status_code == 201 and bool(self.water_id),
            f"Status: {r_post.status_code}",
        )

        # GET List
        r_list = requests.get(f"{self.base_url}/water-logs", headers=headers)
        self.assert_test(
            "GET /water-logs -> 200 OK (List riwayat air)",
            r_list.status_code == 200 and isinstance(r_list.json(), list),
            f"Status: {r_list.status_code}",
        )

        # GET Daily Total
        r_tot = requests.get(
            f"{self.base_url}/water-logs/daily-total?log_date={self.today_str}", headers=headers
        )
        self.assert_test(
            "GET /water-logs/daily-total -> 200 OK (Total konsumsi harian)",
            r_tot.status_code == 200 and r_tot.json().get("total_ml", 0) >= 500,
            f"Status: {r_tot.status_code}",
        )

        # GET By ID
        r_get = requests.get(f"{self.base_url}/water-logs/{self.water_id}", headers=headers)
        self.assert_test(
            "GET /water-logs/{id} -> 200 OK (Ambil detail catatan air)",
            r_get.status_code == 200 and r_get.json().get("id") == self.water_id,
            f"Status: {r_get.status_code}",
        )

        # PATCH By ID
        r_patch = requests.patch(
            f"{self.base_url}/water-logs/{self.water_id}",
            json={"amount": 600, "notes": "Minum 600 ml"},
            headers=headers,
        )
        self.assert_test(
            "PATCH /water-logs/{id} -> 200 OK (Edit catatan air)",
            r_patch.status_code == 200 and float(r_patch.json().get("amount", 0)) == 600,
            f"Status: {r_patch.status_code}",
        )

        # DELETE By ID
        r_del = requests.delete(f"{self.base_url}/water-logs/{self.water_id}", headers=headers)
        self.assert_test(
            "DELETE /water-logs/{id} -> 204 No Content (Hapus catatan air)",
            r_del.status_code == 204,
            f"Status: {r_del.status_code}",
        )

    # 5. Pencatatan Tidur (CRUD Lengkap)
    def test_group_sleep_crud(self):
        print(f"\n{BOLD}5. Modul Pencatatan Tidur (5 Endpoint CRUD){RESET}")
        headers = self._auth_headers(self.token_a)

        # POST
        payload = {
            "sleep_date": self.today_str,
            "sleep_start_time": "22:00:00",
            "sleep_end_time": "06:00:00",
            "quality": "baik",
            "notes": "Tidur malam",
        }
        r_post = requests.post(f"{self.base_url}/sleep-logs", json=payload, headers=headers)
        res = r_post.json() if r_post.status_code == 201 else {}
        self.sleep_id = res.get("data", {}).get("id")
        self.assert_test(
            "POST /sleep-logs -> 201 Created (Tambah catatan tidur)",
            r_post.status_code == 201 and bool(self.sleep_id),
            f"Status: {r_post.status_code}",
        )

        # GET List
        r_list = requests.get(f"{self.base_url}/sleep-logs", headers=headers)
        self.assert_test(
            "GET /sleep-logs -> 200 OK (List riwayat tidur)",
            r_list.status_code == 200 and isinstance(r_list.json(), list),
            f"Status: {r_list.status_code}",
        )

        # GET By ID
        r_get = requests.get(f"{self.base_url}/sleep-logs/{self.sleep_id}", headers=headers)
        self.assert_test(
            "GET /sleep-logs/{id} -> 200 OK (Ambil detail catatan tidur)",
            r_get.status_code == 200 and r_get.json().get("id") == self.sleep_id,
            f"Status: {r_get.status_code}",
        )

        # PATCH By ID
        r_patch = requests.patch(
            f"{self.base_url}/sleep-logs/{self.sleep_id}",
            json={"quality": "cukup", "notes": "Catatan tidur diubah"},
            headers=headers,
        )
        self.assert_test(
            "PATCH /sleep-logs/{id} -> 200 OK (Edit catatan tidur)",
            r_patch.status_code == 200 and r_patch.json().get("quality") == "cukup",
            f"Status: {r_patch.status_code}",
        )

        # DELETE By ID
        r_del = requests.delete(f"{self.base_url}/sleep-logs/{self.sleep_id}", headers=headers)
        self.assert_test(
            "DELETE /sleep-logs/{id} -> 204 No Content (Hapus catatan tidur)",
            r_del.status_code == 204,
            f"Status: {r_del.status_code}",
        )

    # 6. Pencatatan Aktivitas Fisik (CRUD Lengkap)
    def test_group_activity_crud(self):
        print(f"\n{BOLD}6. Modul Pencatatan Aktivitas Fisik (5 Endpoint CRUD){RESET}")
        headers = self._auth_headers(self.token_a)

        # POST
        payload = {
            "activity_type": "Lari Pagi",
            "activity_date": self.today_str,
            "duration_minutes": 30,
            "intensity": "sedang",
            "notes": "Keliling kompleks",
        }
        r_post = requests.post(f"{self.base_url}/activity-logs", json=payload, headers=headers)
        res = r_post.json() if r_post.status_code == 201 else {}
        self.act_id = res.get("data", {}).get("id")
        self.assert_test(
            "POST /activity-logs -> 201 Created (Tambah catatan aktivitas)",
            r_post.status_code == 201 and bool(self.act_id),
            f"Status: {r_post.status_code}",
        )

        # GET List
        r_list = requests.get(f"{self.base_url}/activity-logs", headers=headers)
        self.assert_test(
            "GET /activity-logs -> 200 OK (List riwayat aktivitas)",
            r_list.status_code == 200 and isinstance(r_list.json(), list),
            f"Status: {r_list.status_code}",
        )

        # GET By ID
        r_get = requests.get(f"{self.base_url}/activity-logs/{self.act_id}", headers=headers)
        self.assert_test(
            "GET /activity-logs/{id} -> 200 OK (Ambil detail catatan aktivitas)",
            r_get.status_code == 200 and r_get.json().get("id") == self.act_id,
            f"Status: {r_get.status_code}",
        )

        # PATCH By ID
        r_patch = requests.patch(
            f"{self.base_url}/activity-logs/{self.act_id}",
            json={"duration_minutes": 45, "intensity": "tinggi"},
            headers=headers,
        )
        self.assert_test(
            "PATCH /activity-logs/{id} -> 200 OK (Edit catatan aktivitas)",
            r_patch.status_code == 200 and r_patch.json().get("duration_minutes") == 45,
            f"Status: {r_patch.status_code}",
        )

        # DELETE By ID
        r_del = requests.delete(f"{self.base_url}/activity-logs/{self.act_id}", headers=headers)
        self.assert_test(
            "DELETE /activity-logs/{id} -> 204 No Content (Hapus catatan aktivitas)",
            r_del.status_code == 204,
            f"Status: {r_del.status_code}",
        )

    # 7. Target Kesehatan (CRUD Lengkap + Templates + Cancel)
    def test_group_targets_crud(self):
        print(f"\n{BOLD}7. Modul Target Kesehatan (8 Endpoint Lengkap){RESET}")
        headers = self._auth_headers(self.token_a)

        # 1. GET Templates
        r_tpl = requests.get(f"{self.base_url}/targets/templates", headers=headers)
        templates = r_tpl.json() if r_tpl.status_code == 200 else []
        self.assert_test(
            "GET /targets/templates -> 200 OK (Daftar template target sistem)",
            r_tpl.status_code == 200 and len(templates) > 0,
            f"Status: {r_tpl.status_code}, Jumlah: {len(templates)}",
        )

        # 2. POST From Template
        if templates:
            first_tpl_id = templates[0]["id"]
            r_from_tpl = requests.post(
                f"{self.base_url}/targets/from-template",
                json={"template_id": first_tpl_id, "duration_days": 7},
                headers=headers,
            )
            self.target_tpl_id = r_from_tpl.json().get("id")
            self.assert_test(
                "POST /targets/from-template -> 201 Created (Adopsi target dari template)",
                r_from_tpl.status_code == 201 and bool(self.target_tpl_id),
                f"Status: {r_from_tpl.status_code}",
            )

        # 3. POST Manual Target
        r_man = requests.post(
            f"{self.base_url}/targets",
            json={
                "name": f"Target Olahraga Manual {self.timestamp}",
                "description": "Latihan olahraga harian",
                "category": "aktivitas",
                "target_value": 30,
                "unit": "menit",
                "frequency": "harian",
                "duration_days": 14,
            },
            headers=headers,
        )
        self.target_manual_id = r_man.json().get("id") if r_man.status_code == 201 else None
        self.assert_test(
            "POST /targets -> 201 Created (Buat target manual)",
            r_man.status_code == 201 and bool(self.target_manual_id),
            f"Status: {r_man.status_code}, Response: {r_man.text}",
        )

        # 4. GET List Targets
        r_list = requests.get(f"{self.base_url}/targets", headers=headers)
        self.assert_test(
            "GET /targets -> 200 OK (List target pengguna)",
            r_list.status_code == 200 and isinstance(r_list.json(), list),
            f"Status: {r_list.status_code}",
        )

        # ID target untuk pengujian lanjutan GET, PATCH, CANCEL, DELETE
        target_test_id = self.target_manual_id or self.target_tpl_id

        # 5. GET By ID
        if target_test_id:
            r_get = requests.get(f"{self.base_url}/targets/{target_test_id}", headers=headers)
            self.assert_test(
                "GET /targets/{id} -> 200 OK (Detail target)",
                r_get.status_code == 200 and r_get.json().get("id") == target_test_id,
                f"Status: {r_get.status_code}, Response: {r_get.text}",
            )

            # 6. PATCH By ID
            r_patch = requests.patch(
                f"{self.base_url}/targets/{target_test_id}",
                json={"name": "Target Olahraga (Updated)"},
                headers=headers,
            )
            self.assert_test(
                "PATCH /targets/{id} -> 200 OK (Ubah target)",
                r_patch.status_code == 200 and "Updated" in r_patch.json().get("name", ""),
                f"Status: {r_patch.status_code}, Response: {r_patch.text}",
            )

            # 7. POST Cancel Target
            r_cancel = requests.post(
                f"{self.base_url}/targets/{target_test_id}/cancel", headers=headers
            )
            self.assert_test(
                "POST /targets/{id}/cancel -> 200 OK (Batalkan target)",
                r_cancel.status_code == 200 and r_cancel.json().get("status") == "dibatalkan",
                f"Status: {r_cancel.status_code}, Response: {r_cancel.text}",
            )

            # 8. DELETE Target
            r_del = requests.delete(f"{self.base_url}/targets/{target_test_id}", headers=headers)
            self.assert_test(
                "DELETE /targets/{id} -> 204 No Content (Hapus target)",
                r_del.status_code == 204,
                f"Status: {r_del.status_code}",
            )
        else:
            self.assert_test("Operasi Target By ID", False, "ID target tidak tersedia untuk diuji.")

    # 8. Pengingat & Notifikasi Push (CRUD + Web Push)
    def test_group_reminders_and_push(self):
        print(f"\n{BOLD}8. Modul Pengingat & Push Notification (10 Endpoint Lengkap){RESET}")
        headers = self._auth_headers(self.token_a)

        # 1. GET VAPID Key
        r_vapid = requests.get(f"{self.base_url}/reminders/vapid-public-key", headers=headers)
        self.assert_test(
            "GET /reminders/vapid-public-key -> 200 OK (Ambil VAPID Public Key)",
            r_vapid.status_code == 200 and "public_key" in r_vapid.json(),
            f"Status: {r_vapid.status_code}",
        )

        # 2. POST Create Reminder
        r_post = requests.post(
            f"{self.base_url}/reminders",
            json={"reminder_type": "air", "reminder_time": "09:15:00", "frequency": "harian"},
            headers=headers,
        )
        self.reminder_id = r_post.json().get("id")
        self.assert_test(
            "POST /reminders -> 201 Created (Buat pengingat baru)",
            r_post.status_code == 201 and bool(self.reminder_id),
            f"Status: {r_post.status_code}",
        )

        # 3. GET List Reminders
        r_list = requests.get(f"{self.base_url}/reminders", headers=headers)
        self.assert_test(
            "GET /reminders -> 200 OK (Daftar pengingat pengguna)",
            r_list.status_code == 200 and isinstance(r_list.json(), list),
            f"Status: {r_list.status_code}",
        )

        # 4. GET By ID
        r_get = requests.get(f"{self.base_url}/reminders/{self.reminder_id}", headers=headers)
        self.assert_test(
            "GET /reminders/{id} -> 200 OK (Detail pengingat)",
            r_get.status_code == 200 and r_get.json().get("id") == self.reminder_id,
            f"Status: {r_get.status_code}",
        )

        # 5. PATCH By ID
        r_patch = requests.patch(
            f"{self.base_url}/reminders/{self.reminder_id}",
            json={"reminder_time": "10:30:00"},
            headers=headers,
        )
        self.assert_test(
            "PATCH /reminders/{id} -> 200 OK (Edit jam pengingat)",
            r_patch.status_code == 200 and "10:30" in r_patch.json().get("reminder_time", ""),
            f"Status: {r_patch.status_code}",
        )

        # 6. POST Toggle Active
        r_tog = requests.post(f"{self.base_url}/reminders/{self.reminder_id}/toggle", headers=headers)
        self.assert_test(
            "POST /reminders/{id}/toggle -> 200 OK (Aktifkan/Nonaktifkan pengingat)",
            r_tog.status_code == 200 and r_tog.json().get("is_active") is False,
            f"Status: {r_tog.status_code}",
        )

        # 7. POST Push Subscribe
        sub_body = {
            "endpoint": self.push_endpoint,
            "keys": {
                "p256dh": "BDy76_fake_key_p256dh_abcdef1234567890",
                "auth": "fake_auth_key_12",
            },
        }
        r_sub = requests.post(f"{self.base_url}/reminders/subscribe", json=sub_body, headers=headers)
        self.assert_test(
            "POST /reminders/subscribe -> 201 Created (Registrasi Web Push Subscription)",
            r_sub.status_code == 201 and "endpoint" in r_sub.json(),
            f"Status: {r_sub.status_code}",
        )

        # 8. POST Test Push Notification
        r_tpush = requests.post(f"{self.base_url}/reminders/test-push", headers=headers)
        self.assert_test(
            "POST /reminders/test-push -> 200 OK (Picu pengiriman notifikasi uji coba)",
            r_tpush.status_code == 200 and "status" in r_tpush.json(),
            f"Status: {r_tpush.status_code}",
        )

        # 9. POST Unsubscribe
        r_unsub = requests.post(
            f"{self.base_url}/reminders/unsubscribe?endpoint={self.push_endpoint}", headers=headers
        )
        self.assert_test(
            "POST /reminders/unsubscribe -> 204 No Content (Hapus langganan notifikasi)",
            r_unsub.status_code == 204,
            f"Status: {r_unsub.status_code}",
        )

        # 10. DELETE Reminder
        r_del = requests.delete(f"{self.base_url}/reminders/{self.reminder_id}", headers=headers)
        self.assert_test(
            "DELETE /reminders/{id} -> 204 No Content (Hapus pengingat)",
            r_del.status_code == 204,
            f"Status: {r_del.status_code}",
        )

    # 9. Dashboard & History
    def test_group_dashboard_history(self):
        print(f"\n{BOLD}9. Modul Dashboard & Riwayat (2 Endpoint){RESET}")
        headers = self._auth_headers(self.token_a)

        r_dash = requests.get(f"{self.base_url}/dashboard", headers=headers)
        d = r_dash.json() if r_dash.status_code == 200 else {}
        self.assert_test(
            "GET /dashboard -> 200 OK (Ringkasan metrik & progres hari ini)",
            r_dash.status_code == 200 and "total_points" in d and "current_streak" in d,
            f"Status: {r_dash.status_code}",
        )

        r_hist = requests.get(f"{self.base_url}/history", headers=headers)
        self.assert_test(
            "GET /history -> 200 OK (Riwayat agregat aktivitas, air, tidur)",
            r_hist.status_code == 200 and "items" in r_hist.json(),
            f"Status: {r_hist.status_code}",
        )

    # 10. Gamifikasi & Lencana
    def test_group_gamification(self):
        print(f"\n{BOLD}10. Modul Gamifikasi & Badges (2 Endpoint){RESET}")
        headers = self._auth_headers(self.token_a)

        r_sum = requests.get(f"{self.base_url}/gamification/summary", headers=headers)
        self.assert_test(
            "GET /gamification/summary -> 200 OK (Ringkasan poin & streak)",
            r_sum.status_code == 200 and "total_points" in r_sum.json(),
            f"Status: {r_sum.status_code}",
        )

        r_bdg = requests.get(f"{self.base_url}/gamification/badges", headers=headers)
        self.assert_test(
            "GET /gamification/badges -> 200 OK (Daftar seluruh lencana pencapaian)",
            r_bdg.status_code == 200 and len(r_bdg.json()) >= 6,
            f"Status: {r_bdg.status_code}, Jumlah: {len(r_bdg.json())}",
        )

    # 11. Grafik & Analitik
    def test_group_charts(self):
        print(f"\n{BOLD}11. Modul Grafik Analitik (1 Endpoint dengan berbagai parameter){RESET}")
        headers = self._auth_headers(self.token_a)

        r_c1 = requests.get(f"{self.base_url}/charts?period=harian&metric=air", headers=headers)
        self.assert_test(
            "GET /charts?period=harian&metric=air -> 200 OK (Grafik air harian)",
            r_c1.status_code == 200 and "series" in r_c1.json(),
            f"Status: {r_c1.status_code}",
        )

        r_c2 = requests.get(f"{self.base_url}/charts?period=mingguan&metric=aktivitas", headers=headers)
        self.assert_test(
            "GET /charts?period=mingguan&metric=aktivitas -> 200 OK (Grafik aktivitas mingguan)",
            r_c2.status_code == 200 and "series" in r_c2.json(),
            f"Status: {r_c2.status_code}",
        )

    # 12. Keamanan & Isolasi Data (Multi-Tenant User Isolation)
    def test_group_security_isolation(self):
        print(f"\n{BOLD}12. Keamanan & Isolasi Data Antar-Pengguna (User A vs User B){RESET}")
        email_b = f"iso_b_{self.timestamp}@welltrack.id"
        self.session.post(
            f"{self.base_url}/auth/register",
            json={
                "name": "User B",
                "email": email_b,
                "password": "Password123!",
                "confirm_password": "Password123!",
            },
        )
        r_log_b = self.session.post(
            f"{self.base_url}/auth/login",
            json={"email": email_b, "password": "Password123!"},
        )
        token_b = r_log_b.json().get("access_token")
        headers_b = self._auth_headers(token_b)

        # Buat target baru milik A untuk dicoba diretas oleh B
        r_tgt = requests.post(
            f"{self.base_url}/targets",
            json={
                "name": "Target Rahasia A",
                "category": "air",
                "target_value": 2000,
                "unit": "ml",
                "frequency": "harian",
                "duration_days": 3,
            },
            headers=self._auth_headers(self.token_a),
        )
        secret_id = r_tgt.json().get("id")

        # B mencoba membaca target milik A
        r_steal = requests.get(f"{self.base_url}/targets/{secret_id}", headers=headers_b)
        self.assert_test(
            "User B dilarang membaca target User A -> 404 Not Found (Data tidak bocor)",
            r_steal.status_code == 404,
            f"Status: {r_steal.status_code}",
        )

        # B mencoba membatalkan target milik A
        r_hack = requests.post(f"{self.base_url}/targets/{secret_id}/cancel", headers=headers_b)
        self.assert_test(
            "User B dilarang membatalkan target User A -> 404 Not Found",
            r_hack.status_code == 404,
            f"Status: {r_hack.status_code}",
        )

    # 13. Validasi Error
    def test_group_validation_errors(self):
        print(f"\n{BOLD}13. Validasi Bisnis & Format Error Bahasa Indonesia (HTTP 422){RESET}")
        r_empty = self.session.post(f"{self.base_url}/auth/register", json={})
        errors = [e.get("message") for e in r_empty.json().get("errors", [])]
        self.assert_test(
            "Validasi form kosong menghasilkan 422 dan pesan 'Email wajib diisi.'",
            r_empty.status_code == 422 and "Email wajib diisi." in errors,
            f"Status: {r_empty.status_code}, Errors: {errors}",
        )

        # Air melebihi batas 5.000 ml
        r_water_over = requests.post(
            f"{self.base_url}/water-logs",
            json={"log_date": self.today_str, "log_time": "10:00:00", "amount": 9999, "unit": "ml"},
            headers=self._auth_headers(self.token_a),
        )
        self.assert_test(
            "Input catatan air > 5.000 ml ditolak dengan 422",
            r_water_over.status_code == 422,
            f"Status: {r_water_over.status_code}",
        )

    # 14. 3 Zona Waktu Indonesia (WIB, WITA, WIT)
    def test_group_indonesian_timezones(self):
        print(f"\n{BOLD}14. Dukungan 3 Zona Waktu Indonesia (WIB, WITA, WIT & Header X-Timezone){RESET}")

        # Test 1: Dashboard dengan X-Timezone: Asia/Jakarta (WIB)
        h_wib = self._auth_headers(self.token_a)
        h_wib["X-Timezone"] = "Asia/Jakarta"
        r_wib = requests.get(f"{self.base_url}/dashboard", headers=h_wib)
        self.assert_test(
            "GET /dashboard dengan X-Timezone: Asia/Jakarta (WIB) -> 200 OK",
            r_wib.status_code == 200 and "total_points" in r_wib.json(),
            f"Status: {r_wib.status_code}",
        )

        # Test 2: Dashboard dengan X-Timezone: Asia/Makassar (WITA)
        h_wita = self._auth_headers(self.token_a)
        h_wita["X-Timezone"] = "Asia/Makassar"
        r_wita = requests.get(f"{self.base_url}/dashboard", headers=h_wita)
        self.assert_test(
            "GET /dashboard dengan X-Timezone: Asia/Makassar (WITA) -> 200 OK",
            r_wita.status_code == 200 and "total_points" in r_wita.json(),
            f"Status: {r_wita.status_code}",
        )

        # Test 3: Dashboard dengan X-Timezone: Asia/Jayapura (WIT)
        h_wit = self._auth_headers(self.token_a)
        h_wit["X-Timezone"] = "Asia/Jayapura"
        r_wit = requests.get(f"{self.base_url}/dashboard", headers=h_wit)
        self.assert_test(
            "GET /dashboard dengan X-Timezone: Asia/Jayapura (WIT) -> 200 OK",
            r_wit.status_code == 200 and "total_points" in r_wit.json(),
            f"Status: {r_wit.status_code}",
        )

        # Test 4: Dashboard dengan zona waktu asing -> Fallback aman ke WITA (200 OK)
        h_foreign = self._auth_headers(self.token_a)
        h_foreign["X-Timezone"] = "America/New_York"
        r_foreign = requests.get(f"{self.base_url}/dashboard", headers=h_foreign)
        self.assert_test(
            "GET /dashboard dengan zona waktu di luar Indonesia -> Fallback aman ke WITA (200 OK)",
            r_foreign.status_code == 200 and "total_points" in r_foreign.json(),
            f"Status: {r_foreign.status_code}",
        )

        # Test 5: Charts harian dengan X-Timezone: WIB
        r_chart_wib = requests.get(f"{self.base_url}/charts?period=harian&metric=air", headers=h_wib)
        self.assert_test(
            "GET /charts?period=harian dengan X-Timezone: Asia/Jakarta (WIB) -> 200 OK",
            r_chart_wib.status_code == 200 and "series" in r_chart_wib.json(),
            f"Status: {r_chart_wib.status_code}",
        )

        # Test 6: Charts mingguan dengan X-Timezone: WIT
        r_chart_wit = requests.get(f"{self.base_url}/charts?period=mingguan&metric=aktivitas", headers=h_wit)
        self.assert_test(
            "GET /charts?period=mingguan dengan X-Timezone: Asia/Jayapura (WIT) -> 200 OK",
            r_chart_wit.status_code == 200 and "series" in r_chart_wit.json(),
            f"Status: {r_chart_wit.status_code}",
        )

        # Test 7: Catat tidur dengan X-Timezone: Asia/Jakarta (WIB)
        sleep_payload = {
            "sleep_date": self.today_str,
            "sleep_start_time": "23:00:00",
            "sleep_end_time": "07:00:00",
            "quality": "baik",
        }
        r_sleep = requests.post(f"{self.base_url}/sleep-logs", json=sleep_payload, headers=h_wib)
        dur = r_sleep.json().get("data", {}).get("duration_minutes") if r_sleep.status_code == 201 else None
        self.assert_test(
            "POST /sleep-logs dengan X-Timezone: Asia/Jakarta -> 201 Created & durasi 480 menit",
            r_sleep.status_code == 201 and dur == 480,
            f"Status: {r_sleep.status_code}, Body: {r_sleep.text[:100]}",
        )
        if r_sleep.status_code == 201:
            sid = r_sleep.json().get("data", {}).get("id")
            if sid:
                requests.delete(f"{self.base_url}/sleep-logs/{sid}", headers=h_wib)


def main():
    parser = argparse.ArgumentParser(description="WellTrack Comprehensive API Test Suite")
    parser.add_argument(
        "--base",
        default="http://127.0.0.1:8000/api/v1",
        help="Base URL API (default: http://127.0.0.1:8000/api/v1)",
    )
    args = parser.parse_args()

    tester = FullAPITester(base_url=args.base)
    tester.run_all()


if __name__ == "__main__":
    main()
