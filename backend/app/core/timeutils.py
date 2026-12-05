from datetime import date, datetime, time
from zoneinfo import ZoneInfo

from app.core.config import settings

APP_TZ = ZoneInfo(settings.APP_TIMEZONE)

# Pemetaan 3 Zona Waktu Resmi Indonesia (WIB, WITA, WIT)
INDONESIA_TIMEZONES: dict[str, str] = {
    "WIB": "Asia/Jakarta",
    "WITA": "Asia/Makassar",
    "WIT": "Asia/Jayapura",
    "Asia/Jakarta": "Asia/Jakarta",
    "Asia/Pontianak": "Asia/Jakarta",
    "Asia/Makassar": "Asia/Makassar",
    "Asia/Ujung_Pandang": "Asia/Makassar",
    "Asia/Jayapura": "Asia/Jayapura",
}


def resolve_indonesia_tz(name: str | None = None) -> ZoneInfo:
    """Menerjemahkan nama zona waktu Indonesia (WIB, WITA, WIT atau string IANA).
    Fokus ketat pada 3 zona waktu resmi Indonesia. Jika tidak terdaftar/di luar Indonesia,
    default kembali ke zona waktu konfigurasi aplikasi (WITA / Asia/Makassar)."""
    if name:
        clean = name.strip()
        upper = clean.upper()
        if upper in INDONESIA_TIMEZONES:
            return ZoneInfo(INDONESIA_TIMEZONES[upper])
        if clean in INDONESIA_TIMEZONES:
            return ZoneInfo(INDONESIA_TIMEZONES[clean])
    return APP_TZ


def now_local(tz_name: str | None = None) -> datetime:
    """Waktu sekarang di zona waktu Indonesia terpilih (default: APP_TIMEZONE)."""
    return datetime.now(resolve_indonesia_tz(tz_name))


def today_local(tz_name: str | None = None) -> date:
    """Tanggal 'hari ini' menurut zona waktu Indonesia terpilih."""
    return now_local(tz_name).date()


def max_allowed_date() -> date:
    """Batas tanggal maksimum untuk validasi 'tidak boleh di masa depan'.
    Menggunakan zona waktu paling depan di Indonesia (WIT / Asia/Jayapura, UTC+9).
    Dengan demikian, pengguna di WIB, WITA, maupun WIT tidak akan pernah ditolak
    saat mencatat aktivitas pada pergantian hari."""
    return datetime.now(ZoneInfo("Asia/Jayapura")).date()


def _shift_time(t: time, src_tz: ZoneInfo, dst_tz: ZoneInfo) -> time:
    """Menggeser waktu (tanpa tanggal) dari src_tz ke dst_tz secara konsisten."""
    base_date = datetime.now(APP_TZ).date()
    dt_src = datetime.combine(
        base_date, t.replace(second=0, microsecond=0, tzinfo=None), tzinfo=src_tz
    )
    return dt_src.astimezone(dst_tz).time().replace(second=0, microsecond=0, tzinfo=None)


def convert_time_to_app_tz(t: time, tz_name: str | None = None) -> time:
    """Mengonversi jam input dari zona waktu user (WIB/WITA/WIT) ke zona server APP_TZ."""
    user_tz = resolve_indonesia_tz(tz_name)
    if user_tz == APP_TZ:
        return t.replace(second=0, microsecond=0, tzinfo=None)
    return _shift_time(t, user_tz, APP_TZ)


def convert_time_from_app_tz(t: time, tz_name: str | None = None) -> time:
    """Mengonversi jam dari zona server APP_TZ ke zona waktu user (WIB/WITA/WIT)."""
    user_tz = resolve_indonesia_tz(tz_name)
    if user_tz == APP_TZ:
        return t.replace(second=0, microsecond=0, tzinfo=None)
    return _shift_time(t, APP_TZ, user_tz)

