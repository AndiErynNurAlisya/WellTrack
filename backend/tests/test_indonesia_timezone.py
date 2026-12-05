"""Unit test suite untuk fitur 3 Zona Waktu Indonesia (WIB, WITA, WIT).

Menguji:
1. Pemetaan kamus INDONESIA_TIMEZONES
2. Logika resolve_indonesia_tz (case-insensitive, IANA, fallback protektif)
3. Logika now_local dan today_local
4. Logika max_allowed_date (pinned ke Asia/Jayapura / WIT)
5. Validasi Pydantic Schema masa depan (WaterLogCreate, SleepLogCreate, ActivityLogCreate)
6. Logika compute_sleep_window dengan berbagai zona waktu Indonesia
7. Injeksi dependency RequestTimezone (get_request_timezone)
"""

from datetime import date, datetime, time, timedelta
from zoneinfo import ZoneInfo
import pytest
from pydantic import ValidationError

from app.core.config import settings
from app.core.dependencies import get_request_timezone
from app.core.timeutils import (
    APP_TZ,
    INDONESIA_TIMEZONES,
    convert_time_from_app_tz,
    convert_time_to_app_tz,
    max_allowed_date,
    now_local,
    resolve_indonesia_tz,
    today_local,
)
from app.crud.sleep_log import InvalidSleepTime, compute_sleep_window
from app.schemas.activity_log import ActivityLogCreate
from app.schemas.sleep_log import SleepLogCreate
from app.schemas.water_log import WaterLogCreate


class DummyRequest:
    def __init__(self, headers: dict[str, str] | None = None):
        self.headers = headers or {}


def test_indonesia_timezones_mapping():
    """Memastikan kamus zona waktu berisi 3 zona waktu resmi dan alias IANA."""
    assert INDONESIA_TIMEZONES["WIB"] == "Asia/Jakarta"
    assert INDONESIA_TIMEZONES["WITA"] == "Asia/Makassar"
    assert INDONESIA_TIMEZONES["WIT"] == "Asia/Jayapura"
    assert INDONESIA_TIMEZONES["Asia/Jakarta"] == "Asia/Jakarta"
    assert INDONESIA_TIMEZONES["Asia/Makassar"] == "Asia/Makassar"
    assert INDONESIA_TIMEZONES["Asia/Jayapura"] == "Asia/Jayapura"
    assert INDONESIA_TIMEZONES["Asia/Pontianak"] == "Asia/Jakarta"
    assert INDONESIA_TIMEZONES["Asia/Ujung_Pandang"] == "Asia/Makassar"


def test_resolve_indonesia_tz_valid():
    """Memastikan fungsi resolve_indonesia_tz mengenali WIB, WITA, WIT baik huruf besar/kecil."""
    assert resolve_indonesia_tz("WIB") == ZoneInfo("Asia/Jakarta")
    assert resolve_indonesia_tz("wib") == ZoneInfo("Asia/Jakarta")
    assert resolve_indonesia_tz("WITA") == ZoneInfo("Asia/Makassar")
    assert resolve_indonesia_tz("wita") == ZoneInfo("Asia/Makassar")
    assert resolve_indonesia_tz("WIT") == ZoneInfo("Asia/Jayapura")
    assert resolve_indonesia_tz("wit") == ZoneInfo("Asia/Jayapura")

    # IANA format
    assert resolve_indonesia_tz("Asia/Jakarta") == ZoneInfo("Asia/Jakarta")
    assert resolve_indonesia_tz("Asia/Makassar") == ZoneInfo("Asia/Makassar")
    assert resolve_indonesia_tz("Asia/Jayapura") == ZoneInfo("Asia/Jayapura")


def test_resolve_indonesia_tz_fallback_foreign():
    """Memastikan zona waktu asing/di luar Indonesia ditolak dan fallback ke APP_TZ (WITA)."""
    assert resolve_indonesia_tz("America/New_York") == APP_TZ
    assert resolve_indonesia_tz("Europe/London") == APP_TZ
    assert resolve_indonesia_tz("UTC") == APP_TZ
    assert resolve_indonesia_tz("Asia/Tokyo") == APP_TZ
    assert resolve_indonesia_tz("Invalid/Zone") == APP_TZ
    assert resolve_indonesia_tz("") == APP_TZ
    assert resolve_indonesia_tz("   ") == APP_TZ
    assert resolve_indonesia_tz(None) == APP_TZ


def test_now_local_and_today_local():
    """Memastikan selisih waktu antar zona waktu Indonesia (WIB +1 = WITA, WITA +1 = WIT)."""
    now_wib = now_local("WIB")
    now_wita = now_local("WITA")
    now_wit = now_local("WIT")

    assert now_wita.hour == (now_wib.hour + 1) % 24
    assert now_wit.hour == (now_wita.hour + 1) % 24
    assert now_wit.hour == (now_wib.hour + 2) % 24

    today_wib = today_local("WIB")
    today_wita = today_local("WITA")
    today_wit = today_local("WIT")
    assert isinstance(today_wib, date)
    assert isinstance(today_wita, date)
    assert isinstance(today_wit, date)


def test_max_allowed_date_pinned_to_wit():
    """Memastikan max_allowed_date selalu >= tanggal di zona WIB dan WITA."""
    max_d = max_allowed_date()
    assert max_d >= today_local("WIB")
    assert max_d >= today_local("WITA")
    assert max_d == today_local("WIT")


def test_water_log_future_date_validation():
    """Memastikan input log air pada max_allowed_date lolos dan masa depan ditolak."""
    max_d = max_allowed_date()
    log_valid = WaterLogCreate(log_date=max_d, log_time=time(8, 0), amount=250, unit="ml")
    assert log_valid.log_date == max_d

    with pytest.raises(ValidationError) as exc:
        WaterLogCreate(log_date=max_d + timedelta(days=1), log_time=time(8, 0), amount=250, unit="ml")
    assert "Tanggal tidak boleh di masa depan" in str(exc.value)


def test_sleep_log_future_date_validation():
    """Memastikan input log tidur pada max_allowed_date lolos dan masa depan ditolak."""
    max_d = max_allowed_date()
    log_valid = SleepLogCreate(sleep_date=max_d, sleep_start_time=time(22, 0), sleep_end_time=time(6, 0))
    assert log_valid.sleep_date == max_d

    with pytest.raises(ValidationError) as exc:
        SleepLogCreate(sleep_date=max_d + timedelta(days=1), sleep_start_time=time(22, 0), sleep_end_time=time(6, 0))
    assert "Tanggal tidak boleh di masa depan" in str(exc.value)


def test_activity_log_future_date_validation():
    """Memastikan input log aktivitas pada max_allowed_date lolos dan masa depan ditolak."""
    max_d = max_allowed_date()
    log_valid = ActivityLogCreate(activity_type="Jogging", activity_date=max_d, duration_minutes=30, intensity="sedang")
    assert log_valid.activity_date == max_d

    with pytest.raises(ValidationError) as exc:
        ActivityLogCreate(activity_type="Jogging", activity_date=max_d + timedelta(days=1), duration_minutes=30, intensity="sedang")
    assert "Tanggal tidak boleh di masa depan" in str(exc.value)


def test_compute_sleep_window_with_zones():
    """Memastikan compute_sleep_window menghitung durasi dan zona waktu secara akurat."""
    test_date = date(2026, 11, 26)
    start_t = time(23, 0)
    end_t = time(7, 0)

    for tz_str in ["WIB", "WITA", "WIT"]:
        tz_obj = resolve_indonesia_tz(tz_str)
        start_dt, end_dt, duration = compute_sleep_window(test_date, start_t, end_t, tz=tz_obj)

        assert duration == 480  # 8 jam = 480 menit
        assert start_dt.tzinfo == tz_obj
        assert end_dt.tzinfo == tz_obj
        assert end_dt.day == test_date.day + 1


def test_compute_sleep_window_invalid_time():
    """Memastikan start_time == end_time memunculkan InvalidSleepTime."""
    with pytest.raises(InvalidSleepTime) as exc:
        compute_sleep_window(date(2026, 11, 26), time(8, 0), time(8, 0))
    assert "Waktu tidur dan waktu bangun tidak boleh sama" in str(exc.value)


def test_get_request_timezone_header_dependency():
    """Memastikan get_request_timezone mengekstrak header X-Timezone dengan benar."""
    assert get_request_timezone(x_timezone="Asia/Jakarta") == "Asia/Jakarta"
    assert get_request_timezone(x_timezone=None) is None
    assert get_request_timezone() is None


def test_reminder_time_conversion_across_zones():
    """Memastikan jam pengingat antar WIB/WITA/WIT konsisten terhadap APP_TZ."""
    stored_from_wib = convert_time_to_app_tz(time(14, 15), "WIB")
    stored_from_wita = convert_time_to_app_tz(time(15, 15), "WITA")
    stored_from_wit = convert_time_to_app_tz(time(16, 15), "WIT")

    assert stored_from_wib == stored_from_wita == stored_from_wit
    assert convert_time_from_app_tz(stored_from_wib, "WIB") == time(14, 15)
    assert convert_time_from_app_tz(stored_from_wib, "WITA") == time(15, 15)
    assert convert_time_from_app_tz(stored_from_wib, "WIT") == time(16, 15)
