// Konfigurasi 3 Zona Waktu Resmi Indonesia (WIB, WITA, WIT)
export const INDONESIA_TIMEZONES = {
  WIB: {
    key: 'WIB',
    name: 'Waktu Indonesia Barat',
    short: 'WIB',
    offset: 'UTC+7',
    offsetText: 'UTC+7',
    label: 'UTC+7',
    iana: 'Asia/Jakarta',
    description: 'Jakarta, Sumatera, Jawa, Kalbar, Kalteng',
  },
  WITA: {
    key: 'WITA',
    name: 'Waktu Indonesia Tengah',
    short: 'WITA',
    offset: 'UTC+8',
    offsetText: 'UTC+8',
    label: 'UTC+8',
    iana: 'Asia/Makassar',
    description: 'Makassar, Bali, NTB, NTT, Kalsel, Kaltim, Sulawesi',
  },
  WIT: {
    key: 'WIT',
    name: 'Waktu Indonesia Timur',
    short: 'WIT',
    offset: 'UTC+9',
    offsetText: 'UTC+9',
    label: 'UTC+9',
    iana: 'Asia/Jayapura',
    description: 'Maluku, Maluku Utara, Papua',
  },
};

const TIMEZONE_STORAGE_KEY = 'welltrack_indonesia_timezone';

/**
 * Mendeteksi zona waktu Indonesia berdasarkan jam perangkat (laptop / HP) pengguna.
 */
export function detectDeviceIndonesianTimezone() {
  try {
    const tz = Intl.DateTimeFormat().resolvedOptions().timeZone;
    if (tz === 'Asia/Jakarta' || tz === 'Asia/Pontianak') return 'Asia/Jakarta';
    if (tz === 'Asia/Jayapura') return 'Asia/Jayapura';
    if (tz === 'Asia/Makassar' || tz === 'Asia/Ujung_Pandang') return 'Asia/Makassar';

    // Deteksi berdasarkan UTC offset device
    const offset = -new Date().getTimezoneOffset() / 60;
    if (offset === 7) return 'Asia/Jakarta';
    if (offset === 9) return 'Asia/Jayapura';
    if (offset === 8) return 'Asia/Makassar';
  } catch {
    // fallback
  }
  return import.meta.env.VITE_APP_TIMEZONE || 'Asia/Makassar';
}

/**
 * Mengambil zona waktu aktif yang dipilih atau dideteksi secara otomatis.
 */
export function getActiveTimezone() {
  if (typeof localStorage !== 'undefined') {
    const stored = localStorage.getItem(TIMEZONE_STORAGE_KEY);
    if (stored && ['Asia/Jakarta', 'Asia/Makassar', 'Asia/Jayapura'].includes(stored)) {
      return stored;
    }
  }
  return detectDeviceIndonesianTimezone();
}

/**
 * Menyimpan pilihan zona waktu pengguna dan memicu event pembaruan tampilan.
 */
export function setActiveTimezone(tzIana) {
  if (['Asia/Jakarta', 'Asia/Makassar', 'Asia/Jayapura'].includes(tzIana)) {
    if (typeof localStorage !== 'undefined') {
      localStorage.setItem(TIMEZONE_STORAGE_KEY, tzIana);
    }
    if (typeof window !== 'undefined') {
      window.dispatchEvent(new CustomEvent('welltrack:timezone-changed', { detail: { timezone: tzIana } }));
    }
  }
}

/**
 * Menghapus pilihan zona waktu tersimpan agar kembali mengikuti deteksi perangkat.
 */
export function resetActiveTimezone() {
  if (typeof localStorage !== 'undefined') {
    localStorage.removeItem(TIMEZONE_STORAGE_KEY);
  }
  if (typeof window !== 'undefined') {
    window.dispatchEvent(
      new CustomEvent('welltrack:timezone-changed', {
        detail: { timezone: detectDeviceIndonesianTimezone() },
      })
    );
  }
}

/**
 * Mengambil metadata zona waktu aktif (nama, singkatan WIB/WITA/WIT, UTC offset).
 */
export function getTimezoneMeta(iana = getActiveTimezone()) {
  if (iana === 'Asia/Jakarta') return INDONESIA_TIMEZONES.WIB;
  if (iana === 'Asia/Jayapura') return INDONESIA_TIMEZONES.WIT;
  return INDONESIA_TIMEZONES.WITA;
}

export const WITA_TZ = getActiveTimezone();

// Simpan tanggal server terbaru dari /dashboard jika ada
let cachedServerToday = null;

export function setServerToday(dateStr) {
  if (dateStr && /^\d{4}-\d{2}-\d{2}$/.test(dateStr)) {
    cachedServerToday = dateStr;
  }
}

export function formatDateInZone(dateObj, timeZone = getActiveTimezone()) {
  const parts = new Intl.DateTimeFormat('en-CA', {
    timeZone,
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
  }).formatToParts(dateObj);

  const year = parts.find((p) => p.type === 'year')?.value;
  const month = parts.find((p) => p.type === 'month')?.value;
  const day = parts.find((p) => p.type === 'day')?.value;
  return `${year}-${month}-${day}`;
}

/**
 * Mengembalikan tanggal hari ini dalam format YYYY-MM-DD sesuai zona waktu aktif.
 */
export function getTodayDateString(timeZone = getActiveTimezone()) {
  const now = new Date();
  return formatDateInZone(now, timeZone);
}

/**
 * Mengembalikan waktu saat ini di zona waktu Indonesia terpilih (format HH:MM:SS atau HH:MM).
 */
export function getCurrentTimeString(includeSeconds = false, offsetMinutes = 0, timeZone = getActiveTimezone()) {
  const target = new Date(Date.now() + offsetMinutes * 60 * 1000);
  const parts = new Intl.DateTimeFormat('en-GB', {
    timeZone,
    hour: '2-digit',
    minute: '2-digit',
    second: '2-digit',
    hour12: false,
  }).formatToParts(target);

  const hour = parts.find((p) => p.type === 'hour')?.value || '08';
  const minute = parts.find((p) => p.type === 'minute')?.value || '00';
  const second = parts.find((p) => p.type === 'second')?.value || '00';
  return includeSeconds ? `${hour}:${minute}:${second}` : `${hour}:${minute}`;
}

/**
 * Memastikan string waktu dikirim dalam format HH:MM:SS sesuai skema Pydantic time
 */
export function ensureTimeWithSeconds(timeStr) {
  if (!timeStr) return '08:00:00';
  const clean = timeStr.trim();
  if (/^\d{2}:\d{2}$/.test(clean)) {
    return `${clean}:00`;
  }
  return clean;
}

/**
 * Mengambil HH:MM dari string waktu HH:MM:SS atau ISO datetime
 */
export function extractHHMM(timeOrIso) {
  if (!timeOrIso) return '';
  if (/^\d{2}:\d{2}(:\d{2})?/.test(timeOrIso)) {
    return timeOrIso.slice(0, 5);
  }
  try {
    const dt = new Date(timeOrIso);
    if (Number.isNaN(dt.getTime())) return '';
    return new Intl.DateTimeFormat('en-GB', {
      timeZone: getActiveTimezone(),
      hour: '2-digit',
      minute: '2-digit',
      hour12: false,
    }).format(dt);
  } catch {
    return '';
  }
}

/**
 * Format tanggal YYYY-MM-DD menjadi Bahasa Indonesia, misal: "Rabu, 28 Oktober 2026"
 */
export function formatDateIndo(dateInput, options = { withDayName: false, shortMonth: false }) {
  if (!dateInput) return '-';
  try {
    let dt;
    if (typeof dateInput === 'string' && /^\d{4}-\d{2}-\d{2}$/.test(dateInput)) {
      const [y, m, d] = dateInput.split('-').map(Number);
      dt = new Date(Date.UTC(y, m - 1, d, 12, 0, 0));
    } else {
      dt = new Date(dateInput);
    }
    if (Number.isNaN(dt.getTime())) return String(dateInput);

    const fmtOptions = {
      timeZone: getActiveTimezone(),
      day: 'numeric',
      month: options.shortMonth ? 'short' : 'long',
      year: 'numeric',
    };
    if (options.withDayName) {
      fmtOptions.weekday = 'long';
    }
    return new Intl.DateTimeFormat('id-ID', fmtOptions).format(dt);
  } catch {
    return String(dateInput);
  }
}

/**
 * Menghitung pratinjau durasi tidur (menit & teks jam+menit) dari jam mulai dan jam bangun.
 * Menangani lintas tengah malam persis seperti compute_sleep_window di backend.
 */
export function calculateSleepPreview(startTimeStr, endTimeStr) {
  if (!startTimeStr || !endTimeStr) {
    return { valid: false, minutes: 0, text: '-', isOvernight: false, error: null };
  }
  const [sh, sm] = startTimeStr.slice(0, 5).split(':').map(Number);
  const [eh, em] = endTimeStr.slice(0, 5).split(':').map(Number);
  if ([sh, sm, eh, em].some((n) => Number.isNaN(n))) {
    return { valid: false, minutes: 0, text: '-', isOvernight: false, error: 'Format waktu belum lengkap.' };
  }

  const startTotal = sh * 60 + sm;
  let endTotal = eh * 60 + em;
  if (startTotal === endTotal) {
    return {
      valid: false,
      minutes: 0,
      text: '0j 0m',
      isOvernight: false,
      error: 'Waktu tidur dan waktu bangun tidak boleh sama.',
    };
  }

  let isOvernight = false;
  if (endTotal <= startTotal) {
    endTotal += 24 * 60;
    isOvernight = true;
  }

  const minutes = endTotal - startTotal;
  if (minutes > 20 * 60) {
    return {
      valid: false,
      minutes,
      text: formatMinutesToHours(minutes),
      isOvernight,
      error: 'Durasi tidur melebihi 20 jam. Periksa kembali jam tidur dan bangun.',
    };
  }

  return {
    valid: true,
    minutes,
    text: formatMinutesToHours(minutes),
    isOvernight,
    error: null,
  };
}

export function formatMinutesToHours(totalMinutes) {
  const mins = Number(totalMinutes) || 0;
  if (mins <= 0) return '0 mnt';
  const h = Math.floor(mins / 60);
  const m = Math.round(mins % 60);
  if (h === 0) return `${m} mnt`;
  if (m === 0) return `${h} jam`;
  return `${h}j ${m}m`;
}

export function formatNumberId(num, maxFraction = 1) {
  const n = Number(num);
  if (Number.isNaN(n)) return '0';
  return new Intl.NumberFormat('id-ID', {
    maximumFractionDigits: maxFraction,
  }).format(n);
}

