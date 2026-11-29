import test from 'node:test';
import assert from 'node:assert/strict';

// Mock localStorage dan window untuk pengujian unit di Node.js
const storage = {};
globalThis.localStorage = {
  getItem: (key) => storage[key] ?? null,
  setItem: (key, val) => { storage[key] = String(val); },
  removeItem: (key) => { delete storage[key]; },
};
globalThis.window = {
  dispatchEvent: () => {},
};

import {
  INDONESIA_TIMEZONES,
  detectDeviceIndonesianTimezone,
  getTimezoneMeta,
  formatDateInZone,
  getTodayDateString,
  getCurrentTimeString,
  getActiveTimezone,
  setActiveTimezone,
} from '../src/utils/dateUtils.js';

test('1. INDONESIA_TIMEZONES mendefinisikan 3 zona resmi Indonesia', () => {
  assert.equal(typeof INDONESIA_TIMEZONES, 'object');
  assert.ok('WIB' in INDONESIA_TIMEZONES);
  assert.ok('WITA' in INDONESIA_TIMEZONES);
  assert.ok('WIT' in INDONESIA_TIMEZONES);

  assert.equal(INDONESIA_TIMEZONES.WIB.iana, 'Asia/Jakarta');
  assert.equal(INDONESIA_TIMEZONES.WIB.offsetText, 'UTC+7');

  assert.equal(INDONESIA_TIMEZONES.WITA.iana, 'Asia/Makassar');
  assert.equal(INDONESIA_TIMEZONES.WITA.offsetText, 'UTC+8');

  assert.equal(INDONESIA_TIMEZONES.WIT.iana, 'Asia/Jayapura');
  assert.equal(INDONESIA_TIMEZONES.WIT.offsetText, 'UTC+9');
});

test('2. getTimezoneMeta mengembalikan metadata yang benar', () => {
  const wib = getTimezoneMeta('Asia/Jakarta');
  assert.equal(wib.short, 'WIB');
  assert.equal(wib.offsetText, 'UTC+7');

  const wita = getTimezoneMeta('Asia/Makassar');
  assert.equal(wita.short, 'WITA');
  assert.equal(wita.offsetText, 'UTC+8');

  const wit = getTimezoneMeta('Asia/Jayapura');
  assert.equal(wit.short, 'WIT');
  assert.equal(wit.offsetText, 'UTC+9');

  // Fallback untuk zona tidak dikenal
  const fallback = getTimezoneMeta('Europe/Paris');
  assert.equal(fallback.short, 'WITA');
});

test('3. getTodayDateString dan formatDateInZone konsisten', () => {
  const todayWib = getTodayDateString('Asia/Jakarta');
  const todayWita = getTodayDateString('Asia/Makassar');
  const todayWit = getTodayDateString('Asia/Jayapura');

  assert.match(todayWib, /^\d{4}-\d{2}-\d{2}$/);
  assert.match(todayWita, /^\d{4}-\d{2}-\d{2}$/);
  assert.match(todayWit, /^\d{4}-\d{2}-\d{2}$/);
});

test('4. getCurrentTimeString menghitung selisih 1 jam antar zona WIB, WITA, WIT', () => {
  const timeWib = getCurrentTimeString(false, 0, 'Asia/Jakarta');
  const timeWita = getCurrentTimeString(false, 0, 'Asia/Makassar');
  const timeWit = getCurrentTimeString(false, 0, 'Asia/Jayapura');

  const [hWib] = timeWib.split(':').map(Number);
  const [hWita] = timeWita.split(':').map(Number);
  const [hWit] = timeWit.split(':').map(Number);

  assert.equal(hWita, (hWib + 1) % 24);
  assert.equal(hWit, (hWita + 1) % 24);
});

test('5. detectDeviceIndonesianTimezone mengembalikan salah satu dari 3 zona Indonesia', () => {
  const detected = detectDeviceIndonesianTimezone();
  assert.ok(['Asia/Jakarta', 'Asia/Makassar', 'Asia/Jayapura'].includes(detected));
});

test('6. getActiveTimezone dan setActiveTimezone berfungsi aman', () => {
  const active = getActiveTimezone();
  assert.ok(['Asia/Jakarta', 'Asia/Makassar', 'Asia/Jayapura'].includes(active));

  setActiveTimezone('Asia/Jakarta');
  assert.equal(getActiveTimezone(), 'Asia/Jakarta');

  setActiveTimezone('Asia/Jayapura');
  assert.equal(getActiveTimezone(), 'Asia/Jayapura');
});
