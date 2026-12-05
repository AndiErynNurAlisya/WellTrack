from datetime import time

from app.core.timeutils import APP_TZ, convert_time_from_app_tz, convert_time_to_app_tz
from app.crud.reminder import normalize_time


def test_detik_dibuang():
    assert normalize_time(time(7, 0, 45, 123)) == time(7, 0)


def test_menit_tetap():
    assert normalize_time(time(22, 30)) == time(22, 30)


def test_konversi_jam_pengingat_wib_wita_wit():
    # Konsistensi round-trip untuk semua zona waktu Indonesia
    sample = time(15, 30)
    for tz in ("WIB", "WITA", "WIT", "Asia/Jakarta", "Asia/Makassar", "Asia/Jayapura", None):
        stored = convert_time_to_app_tz(sample, tz)
        restored = convert_time_from_app_tz(stored, tz)
        assert restored == sample

    # Selisih antar zona waktu (WITA = WIB + 1 jam, WIT = WIB + 2 jam)
    wib_stored = convert_time_to_app_tz(time(15, 30), "Asia/Jakarta")
    wita_stored = convert_time_to_app_tz(time(16, 30), "Asia/Makassar")
    wit_stored = convert_time_to_app_tz(time(17, 30), "Asia/Jayapura")
    assert wib_stored == wita_stored == wit_stored

    # Jika server APP_TZ = Asia/Makassar (UTC+8), maka 15:30 WIB tersimpan sebagai 16:30
    if str(APP_TZ) == "Asia/Makassar":
        assert wib_stored == time(16, 30)


def test_konversi_jam_pengingat_lintas_tengah_malam():
    # 23:30 WIB == 00:30 WITA == 01:30 WIT
    t_wib = convert_time_to_app_tz(time(23, 30), "Asia/Jakarta")
    t_wita = convert_time_to_app_tz(time(0, 30), "Asia/Makassar")
    t_wit = convert_time_to_app_tz(time(1, 30), "Asia/Jayapura")
    assert t_wib == t_wita == t_wit

    assert convert_time_from_app_tz(t_wib, "Asia/Jakarta") == time(23, 30)
    assert convert_time_from_app_tz(t_wit, "Asia/Jayapura") == time(1, 30)
