-- ============================================================================
-- WellTrack PostgreSQL Database Dump
-- Source      : Neon PostgreSQL (dev / neondb - 5 akun dummy terpilih)
-- Generated   : 2026-12-06 14:04:50
-- Tables      : 10 entitas utama WellTrack + data seed & dummy pengujian
-- Compatibility: PostgreSQL 14+ (psql, pgAdmin Query Tool, DBeaver)
-- Restore CLI : psql -U postgres -d <nama_db> -f dump.sql
-- ============================================================================

SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SET TimeZone = 'Asia/Makassar';

BEGIN;

-- ----------------------------------------------------------------------------
-- 1. Bersihkan tabel lama jika sudah ada (urutan terbalik dependensi FK)
-- ----------------------------------------------------------------------------
DROP TABLE IF EXISTS "water_logs" CASCADE;
DROP TABLE IF EXISTS "user_badges" CASCADE;
DROP TABLE IF EXISTS "targets" CASCADE;
DROP TABLE IF EXISTS "sleep_logs" CASCADE;
DROP TABLE IF EXISTS "reminders" CASCADE;
DROP TABLE IF EXISTS "push_subscriptions" CASCADE;
DROP TABLE IF EXISTS "activity_logs" CASCADE;
DROP TABLE IF EXISTS "users" CASCADE;
DROP TABLE IF EXISTS "target_templates" CASCADE;
DROP TABLE IF EXISTS "badges" CASCADE;

-- ----------------------------------------------------------------------------
-- 2. Struktur Tabel, Constraint, dan Indeks (10 Tabel WellTrack)
-- ----------------------------------------------------------------------------

CREATE TABLE badges (
	name VARCHAR(100) NOT NULL, 
	description TEXT, 
	criteria_type VARCHAR(30) NOT NULL, 
	criteria_value INTEGER NOT NULL, 
	icon_url VARCHAR(255), 
	id UUID NOT NULL, 
	CONSTRAINT pk_badges PRIMARY KEY (id), 
	CONSTRAINT ck_badges_criteria_type_valid CHECK (criteria_type IN ('streak', 'total_logs', 'target_completed')), 
	CONSTRAINT ck_badges_criteria_value_positive CHECK (criteria_value > 0)
);

CREATE TABLE target_templates (
	name VARCHAR(100) NOT NULL, 
	description TEXT, 
	category VARCHAR(20) NOT NULL, 
	target_value NUMERIC(8, 2) NOT NULL, 
	unit VARCHAR(20) NOT NULL, 
	frequency VARCHAR(20) NOT NULL, 
	difficulty VARCHAR(20) NOT NULL, 
	id UUID NOT NULL, 
	CONSTRAINT pk_target_templates PRIMARY KEY (id), 
	CONSTRAINT ck_target_templates_category_valid CHECK (category IN ('aktivitas', 'air', 'tidur')), 
	CONSTRAINT ck_target_templates_target_value_positive CHECK (target_value > 0), 
	CONSTRAINT ck_target_templates_frequency_valid CHECK (frequency IN ('harian', 'mingguan')), 
	CONSTRAINT ck_target_templates_difficulty_valid CHECK (difficulty IN ('mudah', 'sedang', 'sulit'))
);

CREATE TABLE users (
	name VARCHAR(100) NOT NULL, 
	email VARCHAR(150) NOT NULL, 
	password_hash VARCHAR(255) NOT NULL, 
	profile_photo_url VARCHAR(255), 
	total_points INTEGER DEFAULT 0 NOT NULL, 
	current_streak INTEGER DEFAULT 0 NOT NULL, 
	longest_streak INTEGER DEFAULT 0 NOT NULL, 
	last_log_date DATE, 
	id UUID NOT NULL, 
	created_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL, 
	updated_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL, 
	CONSTRAINT pk_users PRIMARY KEY (id), 
	CONSTRAINT uq_users_email UNIQUE (email)
);

CREATE TABLE activity_logs (
	user_id UUID NOT NULL, 
	activity_type VARCHAR(100) NOT NULL, 
	activity_date DATE NOT NULL, 
	duration_minutes INTEGER NOT NULL, 
	intensity VARCHAR(20) NOT NULL, 
	notes TEXT, 
	id UUID NOT NULL, 
	created_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL, 
	updated_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL, 
	CONSTRAINT pk_activity_logs PRIMARY KEY (id), 
	CONSTRAINT ck_activity_logs_duration_positive CHECK (duration_minutes > 0), 
	CONSTRAINT ck_activity_logs_intensity_valid CHECK (intensity IN ('rendah', 'sedang', 'tinggi')), 
	CONSTRAINT fk_activity_logs_user_id_users FOREIGN KEY(user_id) REFERENCES users (id) ON DELETE CASCADE
);
CREATE INDEX idx_activity_logs_user_date ON activity_logs (user_id, activity_date);

CREATE TABLE push_subscriptions (
	user_id UUID NOT NULL, 
	endpoint TEXT NOT NULL, 
	p256dh VARCHAR(255) NOT NULL, 
	auth VARCHAR(255) NOT NULL, 
	id UUID NOT NULL, 
	created_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL, 
	updated_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL, 
	CONSTRAINT pk_push_subscriptions PRIMARY KEY (id), 
	CONSTRAINT fk_push_subscriptions_user_id_users FOREIGN KEY(user_id) REFERENCES users (id) ON DELETE CASCADE, 
	CONSTRAINT uq_push_subscriptions_endpoint UNIQUE (endpoint)
);
CREATE INDEX idx_push_subscriptions_user ON push_subscriptions (user_id);

CREATE TABLE reminders (
	user_id UUID NOT NULL, 
	reminder_type VARCHAR(20) NOT NULL, 
	reminder_time TIME WITHOUT TIME ZONE NOT NULL, 
	frequency VARCHAR(20) NOT NULL, 
	is_active BOOLEAN DEFAULT true NOT NULL, 
	id UUID NOT NULL, 
	created_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL, 
	updated_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL, 
	CONSTRAINT pk_reminders PRIMARY KEY (id), 
	CONSTRAINT ck_reminders_reminder_type_valid CHECK (reminder_type IN ('aktivitas', 'air', 'tidur', 'target')), 
	CONSTRAINT fk_reminders_user_id_users FOREIGN KEY(user_id) REFERENCES users (id) ON DELETE CASCADE
);
CREATE INDEX idx_reminders_user_active ON reminders (user_id, is_active);

CREATE TABLE sleep_logs (
	user_id UUID NOT NULL, 
	sleep_date DATE NOT NULL, 
	sleep_start TIMESTAMP WITH TIME ZONE NOT NULL, 
	sleep_end TIMESTAMP WITH TIME ZONE NOT NULL, 
	duration_minutes INTEGER NOT NULL, 
	quality VARCHAR(20), 
	notes TEXT, 
	id UUID NOT NULL, 
	created_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL, 
	updated_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL, 
	CONSTRAINT pk_sleep_logs PRIMARY KEY (id), 
	CONSTRAINT ck_sleep_logs_end_after_start CHECK (sleep_end > sleep_start), 
	CONSTRAINT ck_sleep_logs_duration_positive CHECK (duration_minutes > 0), 
	CONSTRAINT fk_sleep_logs_user_id_users FOREIGN KEY(user_id) REFERENCES users (id) ON DELETE CASCADE
);
CREATE INDEX idx_sleep_logs_user_date ON sleep_logs (user_id, sleep_date);

CREATE TABLE targets (
	user_id UUID NOT NULL, 
	template_id UUID, 
	name VARCHAR(100) NOT NULL, 
	description TEXT, 
	category VARCHAR(20) NOT NULL, 
	target_value NUMERIC(8, 2) NOT NULL, 
	unit VARCHAR(20) NOT NULL, 
	frequency VARCHAR(20) NOT NULL, 
	start_date DATE NOT NULL, 
	end_date DATE NOT NULL, 
	status VARCHAR(20) DEFAULT 'draft' NOT NULL, 
	id UUID NOT NULL, 
	created_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL, 
	updated_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL, 
	CONSTRAINT pk_targets PRIMARY KEY (id), 
	CONSTRAINT ck_targets_category_valid CHECK (category IN ('aktivitas', 'air', 'tidur')), 
	CONSTRAINT ck_targets_target_value_positive CHECK (target_value > 0), 
	CONSTRAINT ck_targets_frequency_valid CHECK (frequency IN ('harian', 'mingguan')), 
	CONSTRAINT ck_targets_status_valid CHECK (status IN ('draft', 'aktif', 'selesai', 'dibatalkan', 'terlewat')), 
	CONSTRAINT ck_targets_end_after_start CHECK (end_date >= start_date), 
	CONSTRAINT fk_targets_user_id_users FOREIGN KEY(user_id) REFERENCES users (id) ON DELETE CASCADE, 
	CONSTRAINT fk_targets_template_id_target_templates FOREIGN KEY(template_id) REFERENCES target_templates (id) ON DELETE SET NULL
);
CREATE INDEX idx_targets_user_status ON targets (user_id, status);

CREATE TABLE user_badges (
	user_id UUID NOT NULL, 
	badge_id UUID NOT NULL, 
	earned_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL, 
	id UUID NOT NULL, 
	CONSTRAINT pk_user_badges PRIMARY KEY (id), 
	CONSTRAINT uq_user_badges_user_id_badge_id UNIQUE (user_id, badge_id), 
	CONSTRAINT fk_user_badges_user_id_users FOREIGN KEY(user_id) REFERENCES users (id) ON DELETE CASCADE, 
	CONSTRAINT fk_user_badges_badge_id_badges FOREIGN KEY(badge_id) REFERENCES badges (id) ON DELETE CASCADE
);
CREATE INDEX idx_user_badges_user ON user_badges (user_id);

CREATE TABLE water_logs (
	user_id UUID NOT NULL, 
	log_date DATE NOT NULL, 
	log_time TIME WITHOUT TIME ZONE NOT NULL, 
	amount NUMERIC(6, 2) NOT NULL, 
	unit VARCHAR(10) DEFAULT 'ml' NOT NULL, 
	notes TEXT, 
	id UUID NOT NULL, 
	created_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL, 
	updated_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL, 
	CONSTRAINT pk_water_logs PRIMARY KEY (id), 
	CONSTRAINT ck_water_logs_amount_positive CHECK (amount > 0), 
	CONSTRAINT fk_water_logs_user_id_users FOREIGN KEY(user_id) REFERENCES users (id) ON DELETE CASCADE
);
CREATE INDEX idx_water_logs_user_date ON water_logs (user_id, log_date);

-- ----------------------------------------------------------------------------
-- 3. Data Awal (Seed) & Data Dummy Pengujian (5 Akun Terpilih)
-- ----------------------------------------------------------------------------

-- Data tabel: badges (6 baris)
INSERT INTO "badges" ("name", "description", "criteria_type", "criteria_value", "icon_url", "id") VALUES ('Pengguna Aktif', 'Mencatat 30 log kesehatan.', 'total_logs', 30, NULL, '254e21aa-72dc-475f-a4e6-5ba9b24670e8');
INSERT INTO "badges" ("name", "description", "criteria_type", "criteria_value", "icon_url", "id") VALUES ('Langkah Pertama', 'Mencatat log kesehatan pertama.', 'total_logs', 1, NULL, '66d765f3-fe70-4d2c-a893-980dc39284a7');
INSERT INTO "badges" ("name", "description", "criteria_type", "criteria_value", "icon_url", "id") VALUES ('Ahli Lencana', 'Mencatat 100 log kesehatan.', 'total_logs', 100, NULL, 'b04e5550-3aa5-4ebb-9223-04a186686499');
INSERT INTO "badges" ("name", "description", "criteria_type", "criteria_value", "icon_url", "id") VALUES ('Jagoan Streak', 'Streak 30 hari berturut-turut.', 'streak', 30, NULL, 'c62d089b-32e5-469d-90ea-1020a7255c9c');
INSERT INTO "badges" ("name", "description", "criteria_type", "criteria_value", "icon_url", "id") VALUES ('Pengguna Konsisten', 'Streak 7 hari berturut-turut.', 'streak', 7, NULL, 'de5b7299-f5f8-4018-b7f5-8b573f1cd417');
INSERT INTO "badges" ("name", "description", "criteria_type", "criteria_value", "icon_url", "id") VALUES ('Pencapai Target', 'Menyelesaikan 1 target kesehatan.', 'target_completed', 1, NULL, 'e91c007c-c44e-403b-93f2-65546473bb18');

-- Data tabel: target_templates (7 baris)
INSERT INTO "target_templates" ("name", "description", "category", "target_value", "unit", "frequency", "difficulty", "id") VALUES ('Hidrasi Optimal 2,5 Liter', 'Minum air 2.500 ml per hari.', 'air', 2500.00, 'ml', 'harian', 'sedang', '122c9a4f-85ff-473f-a996-668b600edd6f');
INSERT INTO "target_templates" ("name", "description", "category", "target_value", "unit", "frequency", "difficulty", "id") VALUES ('Jalan Kaki 30 Menit', 'Aktivitas fisik ringan 30 menit setiap hari.', 'aktivitas', 30.00, 'menit', 'harian', 'mudah', '2b20c9a7-a5fb-4537-842a-c80e118c5c60');
INSERT INTO "target_templates" ("name", "description", "category", "target_value", "unit", "frequency", "difficulty", "id") VALUES ('Hidrasi Seimbang 2 Liter', 'Minum air 2.000 ml per hari untuk menjaga hidrasi dan konsentrasi.', 'air', 2000.00, 'ml', 'harian', 'mudah', '3aa7f817-f440-494e-a3b8-503eac2b23e7');
INSERT INTO "target_templates" ("name", "description", "category", "target_value", "unit", "frequency", "difficulty", "id") VALUES ('Latihan Intens 300 Menit per Minggu', 'Latihan intensitas tinggi untuk meningkatkan stamina.', 'aktivitas', 300.00, 'menit', 'mingguan', 'sulit', '4625c159-9c1a-4b36-98b6-ce4d25480cb6');
INSERT INTO "target_templates" ("name", "description", "category", "target_value", "unit", "frequency", "difficulty", "id") VALUES ('Tidur Cukup 7 Jam', 'Tidur minimal 7 jam setiap malam.', 'tidur', 420.00, 'menit', 'harian', 'mudah', 'a06d98fb-9f81-49ba-85e9-e908b8e39496');
INSERT INTO "target_templates" ("name", "description", "category", "target_value", "unit", "frequency", "difficulty", "id") VALUES ('Tidur Teratur 8 Jam', 'Tidur 8 jam setiap malam untuk pemulihan optimal.', 'tidur', 480.00, 'menit', 'harian', 'sedang', 'a24074dd-e056-4010-be01-d5f4ed4eb828');
INSERT INTO "target_templates" ("name", "description", "category", "target_value", "unit", "frequency", "difficulty", "id") VALUES ('Olahraga 150 Menit per Minggu', 'Standar aktivitas fisik mingguan untuk kesehatan jantung.', 'aktivitas', 150.00, 'menit', 'mingguan', 'sedang', 'e3bd7c90-cb1f-40d2-a4ae-b6b9b9ef501d');

-- Data tabel: users (5 baris)
INSERT INTO "users" ("name", "email", "password_hash", "profile_photo_url", "total_points", "current_streak", "longest_streak", "last_log_date", "id", "created_at", "updated_at") VALUES ('Andi Eryn Nur Alisya', 'andierynalisya5@gmail.com', '$2b$12$c8ZtObIYdWTJZ.OyZmY9PeBy2bCp6XDRxvdMP7QpEAFDGwVwdBAAy', 'https://api.dicebear.com/7.x/avataaars/svg?seed=Nadia&backgroundColor=c0aede', 175, 2, 2, '2026-12-06', '77413fbf-d0fc-45a9-b9cd-db309a78eeef', '2026-10-28T17:52:45.203418+00:00', '2026-12-06T01:22:18.915419+00:00');
INSERT INTO "users" ("name", "email", "password_hash", "profile_photo_url", "total_points", "current_streak", "longest_streak", "last_log_date", "id", "created_at", "updated_at") VALUES ('alif', 'alif@unhas.ac.id', '$2b$12$UuHFnrENBySfZtkspBhmeO7KqZRd6PrL4uI1Q.7qCICRuSNNNWdsW', 'https://api.dicebear.com/7.x/fun-emoji/svg?seed=Healthy', 50, 1, 1, '2026-10-29', 'f3a3818f-1d7a-4cd2-89dc-bbb8e2e5f7bc', '2026-10-28T19:04:46.870220+00:00', '2026-10-28T19:11:13.508640+00:00');
INSERT INTO "users" ("name", "email", "password_hash", "profile_photo_url", "total_points", "current_streak", "longest_streak", "last_log_date", "id", "created_at", "updated_at") VALUES ('kim ryul', 'andi@gmail.com', '$2b$12$VdLZpjg12qMkswh/t5We9ebBi0bzt/aNMniDeOtltsAj7nvlYLcy.', 'https://api.dicebear.com/7.x/bottts/svg?seed=WellTrack&backgroundColor=b6e3f4', 175, 1, 1, '2026-11-11', 'c1d2c1f3-ae9b-4912-a786-f6cd2c3a608a', '2026-11-11T10:29:51.531261+00:00', '2026-11-11T11:35:20.525046+00:00');
INSERT INTO "users" ("name", "email", "password_hash", "profile_photo_url", "total_points", "current_streak", "longest_streak", "last_log_date", "id", "created_at", "updated_at") VALUES ('Andi Fathir', 'andifathir9090@yahoo.com', '$2b$12$NCpt6F0.8odRpcFC4RR0qeDNsMHmQjUii/NW0IZkjz2u1ICtUps7u', 'https://avatars.githubusercontent.com/u/180742150?s=400&u=1eca3b527e668aa845b709bcf6f39a1847e34494&v=4', 45, 1, 1, '2026-11-19', '985120ac-3841-4a72-8229-b6c5a4990081', '2026-11-19T01:04:12.121605+00:00', '2026-11-19T01:11:48.273709+00:00');
INSERT INTO "users" ("name", "email", "password_hash", "profile_photo_url", "total_points", "current_streak", "longest_streak", "last_log_date", "id", "created_at", "updated_at") VALUES ('Hanifah Atthahirah Basir', 'hanifahatthahirahbasir@gmail.com', '$2b$12$Ddy8Bp3SYpe3m8ZQI0t90OlcqEsRlTrlCg1v96dadjF01HXuhvz4W', NULL, 75, 1, 1, '2026-11-21', 'db1cc6ff-06e6-4f5f-bc33-c72df37c5fbc', '2026-11-21T12:13:31.458902+00:00', '2026-11-21T12:46:37.142684+00:00');

-- Data tabel: activity_logs (11 baris)
INSERT INTO "activity_logs" ("user_id", "activity_type", "activity_date", "duration_minutes", "intensity", "notes", "id", "created_at", "updated_at") VALUES ('77413fbf-d0fc-45a9-b9cd-db309a78eeef', 'Berenang', '2026-10-29', 45, 'sedang', NULL, 'b6a7b0dc-1bc3-4165-a160-7089915e82ae', '2026-10-28T17:54:04.688419+00:00', '2026-10-28T17:54:04.688419+00:00');
INSERT INTO "activity_logs" ("user_id", "activity_type", "activity_date", "duration_minutes", "intensity", "notes", "id", "created_at", "updated_at") VALUES ('77413fbf-d0fc-45a9-b9cd-db309a78eeef', 'basket', '2026-10-29', 30, 'sedang', NULL, 'c906a6e0-cfe6-4d1d-9850-963fd8aa4297', '2026-10-28T17:57:14.040410+00:00', '2026-10-28T17:57:14.040410+00:00');
INSERT INTO "activity_logs" ("user_id", "activity_type", "activity_date", "duration_minutes", "intensity", "notes", "id", "created_at", "updated_at") VALUES ('77413fbf-d0fc-45a9-b9cd-db309a78eeef', 'basket', '2026-10-29', 30, 'sedang', NULL, '06b7ec76-4be1-4533-bb4f-389301218958', '2026-10-28T17:57:58.593006+00:00', '2026-10-28T17:57:58.593006+00:00');
INSERT INTO "activity_logs" ("user_id", "activity_type", "activity_date", "duration_minutes", "intensity", "notes", "id", "created_at", "updated_at") VALUES ('77413fbf-d0fc-45a9-b9cd-db309a78eeef', 'bola2', '2026-10-29', 30, 'sedang', NULL, '7b00cf20-c159-4cfb-a41f-9055c4ba8e59', '2026-10-28T18:01:46.968832+00:00', '2026-10-28T18:01:46.968832+00:00');
INSERT INTO "activity_logs" ("user_id", "activity_type", "activity_date", "duration_minutes", "intensity", "notes", "id", "created_at", "updated_at") VALUES ('f3a3818f-1d7a-4cd2-89dc-bbb8e2e5f7bc', 'Jalan Kaki', '2026-10-29', 45, 'tinggi', 'Keliling kompleks kost', 'fd369efc-afdd-4a9a-9a04-039929f5321b', '2026-10-28T19:06:37.357805+00:00', '2026-10-28T19:06:37.357805+00:00');
INSERT INTO "activity_logs" ("user_id", "activity_type", "activity_date", "duration_minutes", "intensity", "notes", "id", "created_at", "updated_at") VALUES ('f3a3818f-1d7a-4cd2-89dc-bbb8e2e5f7bc', 'Lari / Jogging', '2026-10-29', 50, 'tinggi', 'Dicatat via Catat Cepat Cerdas', '40a8f12a-b7a5-4eba-82a7-cc2e0ad83663', '2026-10-28T19:07:17.140292+00:00', '2026-10-28T19:07:17.140292+00:00');
INSERT INTO "activity_logs" ("user_id", "activity_type", "activity_date", "duration_minutes", "intensity", "notes", "id", "created_at", "updated_at") VALUES ('c1d2c1f3-ae9b-4912-a786-f6cd2c3a608a', 'Senam Aerobik', '2026-11-11', 30, 'tinggi', NULL, '04c67317-cf2b-446a-801b-81c559e76c77', '2026-11-11T11:23:57.728708+00:00', '2026-11-11T11:23:57.728708+00:00');
INSERT INTO "activity_logs" ("user_id", "activity_type", "activity_date", "duration_minutes", "intensity", "notes", "id", "created_at", "updated_at") VALUES ('985120ac-3841-4a72-8229-b6c5a4990081', 'Jalan Kaki', '2026-11-19', 5, 'rendah', NULL, '7d8f1a09-8eb8-469a-a11c-914598c6df15', '2026-11-19T01:08:07.118045+00:00', '2026-11-19T01:08:07.118045+00:00');
INSERT INTO "activity_logs" ("user_id", "activity_type", "activity_date", "duration_minutes", "intensity", "notes", "id", "created_at", "updated_at") VALUES ('db1cc6ff-06e6-4f5f-bc33-c72df37c5fbc', 'mencuci tas', '2026-11-21', 45, 'rendah', NULL, '13f22af1-cb0a-4ccd-900c-e1b808e3b00f', '2026-11-21T12:15:12.465860+00:00', '2026-11-21T12:15:12.465860+00:00');
INSERT INTO "activity_logs" ("user_id", "activity_type", "activity_date", "duration_minutes", "intensity", "notes", "id", "created_at", "updated_at") VALUES ('db1cc6ff-06e6-4f5f-bc33-c72df37c5fbc', 'menjemur pakaian 1 ember', '2026-11-21', 30, 'sedang', NULL, '6504b6d7-e952-401c-be1e-2a8a9ba09424', '2026-11-21T12:35:17.423070+00:00', '2026-11-21T12:35:17.423070+00:00');
INSERT INTO "activity_logs" ("user_id", "activity_type", "activity_date", "duration_minutes", "intensity", "notes", "id", "created_at", "updated_at") VALUES ('77413fbf-d0fc-45a9-b9cd-db309a78eeef', 'Jalan Kaki', '2026-11-30', 30, 'sedang', NULL, '3b14497b-8646-45cd-a31f-7d35c2428e6a', '2026-11-29T16:36:42.462534+00:00', '2026-11-29T16:36:42.462534+00:00');

-- Data tabel: push_subscriptions (2 baris)
INSERT INTO "push_subscriptions" ("user_id", "endpoint", "p256dh", "auth", "id", "created_at", "updated_at") VALUES ('77413fbf-d0fc-45a9-b9cd-db309a78eeef', 'https://fcm.googleapis.com/fcm/send/f0fqng33iJ4:APA91bHtxsHZA9tWrLbWOLB2GUWPWE9ZSCTcozbRm1a7lmpFmuuT03Laoz0V1w_nwF35hRcB4Y7W1qYQhFjI-Tqgcuz7gcI6957keRgJAQ61e57hJhJks3CpHtJuzhZCWP2A8SxsP5Hq', 'BFtSOpHl_1-eBytoJUyiebwMzD0sepACznaGGtt2MgmKK3XHtg2mnvUkTP-iG1rgWyWLjGWdY6LH-7tZcfrbKAQ', 'ROR25UCq3KIZof9SMaV_PQ', '0e13d3a5-1eaa-4ff5-b9ea-285fa20e313f', '2026-11-11T13:11:58.330663+00:00', '2026-11-29T16:46:20.258805+00:00');
INSERT INTO "push_subscriptions" ("user_id", "endpoint", "p256dh", "auth", "id", "created_at", "updated_at") VALUES ('db1cc6ff-06e6-4f5f-bc33-c72df37c5fbc', 'https://fcm.googleapis.com/fcm/send/eQpkAUvqicw:APA91bEGxqcs8uBsAL5f-u-MyIhjxOWf-OGK8XjWtVNHjXFjc0M8HIJJKVHC0SyMHcnkq2RscagSmT3GUYhweiUzu9_U-qc9YJLOH6l7fsDi7e_rRYsboPgePLVrwL2ebi_ImhqSZb_-', 'BJ13RweIEhmlhAzJFaVMGgNMkwhoG1yROG3cr4fdpUKYbmFWyjlndn1EXTJvhNrcz-SVMjlAkjaz7q83mAAtVUk', 'qk3kwN0OSvLj1rOxeQiLaA', 'a115688d-95a4-4074-bb16-7573b7c5827b', '2026-11-21T12:32:40.548689+00:00', '2026-11-21T12:32:40.548689+00:00');

-- Data tabel: reminders (6 baris)
INSERT INTO "reminders" ("user_id", "reminder_type", "reminder_time", "frequency", "is_active", "id", "created_at", "updated_at") VALUES ('77413fbf-d0fc-45a9-b9cd-db309a78eeef', 'air', '00:47:00', 'harian', TRUE, 'ffd7218d-db77-4742-a313-d633f1b6cc65', '2026-10-28T17:59:03.080543+00:00', '2026-11-29T16:46:08.774097+00:00');
INSERT INTO "reminders" ("user_id", "reminder_type", "reminder_time", "frequency", "is_active", "id", "created_at", "updated_at") VALUES ('c1d2c1f3-ae9b-4912-a786-f6cd2c3a608a', 'air', '22:15:00', 'harian', TRUE, 'c3c5395f-84df-43c2-874b-4a27bd8058f9', '2026-11-11T11:36:45.223339+00:00', '2026-11-11T14:14:34.679071+00:00');
INSERT INTO "reminders" ("user_id", "reminder_type", "reminder_time", "frequency", "is_active", "id", "created_at", "updated_at") VALUES ('985120ac-3841-4a72-8229-b6c5a4990081', 'air', '08:15:00', 'harian', TRUE, '409a9566-f348-4b57-8379-6e4ae66fe77a', '2026-11-19T01:14:13.539361+00:00', '2026-11-19T01:14:46.169484+00:00');
INSERT INTO "reminders" ("user_id", "reminder_type", "reminder_time", "frequency", "is_active", "id", "created_at", "updated_at") VALUES ('db1cc6ff-06e6-4f5f-bc33-c72df37c5fbc', 'air', '20:36:00', 'harian', TRUE, '4ed6c3de-c633-4e04-a4dd-55494c2cac5d', '2026-11-21T12:32:54.918165+00:00', '2026-11-21T12:35:56.822344+00:00');
INSERT INTO "reminders" ("user_id", "reminder_type", "reminder_time", "frequency", "is_active", "id", "created_at", "updated_at") VALUES ('77413fbf-d0fc-45a9-b9cd-db309a78eeef', 'air', '16:55:00', 'harian', TRUE, '0041ee4f-f05c-4ce3-9dd9-eb83709d0ee8', '2026-12-05T08:26:36.172115+00:00', '2026-12-05T08:53:54.212022+00:00');
INSERT INTO "reminders" ("user_id", "reminder_type", "reminder_time", "frequency", "is_active", "id", "created_at", "updated_at") VALUES ('77413fbf-d0fc-45a9-b9cd-db309a78eeef', 'air', '19:12:00', 'harian', TRUE, '65cebea9-fce9-47ad-b7a0-105014935007', '2026-12-05T11:11:36.632744+00:00', '2026-12-05T11:11:36.632744+00:00');

-- Data tabel: sleep_logs (11 baris)
INSERT INTO "sleep_logs" ("user_id", "sleep_date", "sleep_start", "sleep_end", "duration_minutes", "quality", "notes", "id", "created_at", "updated_at") VALUES ('77413fbf-d0fc-45a9-b9cd-db309a78eeef', '2026-10-28', '2026-10-28T15:30:00+00:00', '2026-10-28T18:30:00+00:00', 180, 'buruk', NULL, 'a32218c1-1f93-44a3-b5ec-cd00389d669b', '2026-10-28T17:54:48.514680+00:00', '2026-10-28T17:54:48.514680+00:00');
INSERT INTO "sleep_logs" ("user_id", "sleep_date", "sleep_start", "sleep_end", "duration_minutes", "quality", "notes", "id", "created_at", "updated_at") VALUES ('77413fbf-d0fc-45a9-b9cd-db309a78eeef', '2026-10-29', '2026-10-29T15:30:00+00:00', '2026-10-29T23:30:00+00:00', 480, 'baik', 'Dicatat via Catat Cepat Cerdas', 'c9e98572-1ea0-43e8-b503-c8447b47b2df', '2026-10-28T17:55:26.673489+00:00', '2026-10-28T17:55:26.673489+00:00');
INSERT INTO "sleep_logs" ("user_id", "sleep_date", "sleep_start", "sleep_end", "duration_minutes", "quality", "notes", "id", "created_at", "updated_at") VALUES ('f3a3818f-1d7a-4cd2-89dc-bbb8e2e5f7bc', '2026-10-29', '2026-10-29T15:30:00+00:00', '2026-10-29T22:30:00+00:00', 420, 'baik', 'Nyenyak kali', '9302432b-6b4e-475f-a585-0408feebae41', '2026-10-28T19:06:01.229815+00:00', '2026-10-28T19:06:01.229815+00:00');
INSERT INTO "sleep_logs" ("user_id", "sleep_date", "sleep_start", "sleep_end", "duration_minutes", "quality", "notes", "id", "created_at", "updated_at") VALUES ('c1d2c1f3-ae9b-4912-a786-f6cd2c3a608a', '2026-11-10', '2026-11-10T15:30:00+00:00', '2026-11-10T23:30:00+00:00', 480, 'baik', NULL, 'be48227f-a54e-490f-8d1a-abb575a38ba6', '2026-11-11T10:39:45.098609+00:00', '2026-11-11T10:39:45.098609+00:00');
INSERT INTO "sleep_logs" ("user_id", "sleep_date", "sleep_start", "sleep_end", "duration_minutes", "quality", "notes", "id", "created_at", "updated_at") VALUES ('c1d2c1f3-ae9b-4912-a786-f6cd2c3a608a', '2026-11-11', '2026-11-11T15:30:00+00:00', '2026-11-11T23:30:00+00:00', 480, 'baik', NULL, 'f86c3794-9e1b-466c-b27a-8b83e0704a77', '2026-11-11T10:40:15.420246+00:00', '2026-11-11T10:40:15.420246+00:00');
INSERT INTO "sleep_logs" ("user_id", "sleep_date", "sleep_start", "sleep_end", "duration_minutes", "quality", "notes", "id", "created_at", "updated_at") VALUES ('77413fbf-d0fc-45a9-b9cd-db309a78eeef', '2026-11-17', '2026-11-17T14:30:00+00:00', '2026-11-17T22:30:00+00:00', 480, 'baik', NULL, '35e612f7-fc45-447f-b1cb-1edf9f338059', '2026-11-18T06:39:28.976198+00:00', '2026-11-18T06:39:28.976198+00:00');
INSERT INTO "sleep_logs" ("user_id", "sleep_date", "sleep_start", "sleep_end", "duration_minutes", "quality", "notes", "id", "created_at", "updated_at") VALUES ('77413fbf-d0fc-45a9-b9cd-db309a78eeef', '2026-11-18', '2026-11-18T05:30:00+00:00', '2026-11-18T05:35:00+00:00', 5, 'baik', NULL, 'f6dec3e5-b6a2-4f95-ad61-3ca67fddfa21', '2026-11-18T06:42:17.166518+00:00', '2026-11-18T06:42:17.166518+00:00');
INSERT INTO "sleep_logs" ("user_id", "sleep_date", "sleep_start", "sleep_end", "duration_minutes", "quality", "notes", "id", "created_at", "updated_at") VALUES ('985120ac-3841-4a72-8229-b6c5a4990081', '2026-11-19', '2026-11-18T18:30:00+00:00', '2026-11-18T22:30:00+00:00', 240, 'cukup', NULL, 'd46d0a10-2d83-4f30-8261-e721e8b25fcf', '2026-11-19T01:07:34.902203+00:00', '2026-11-19T01:07:34.902203+00:00');
INSERT INTO "sleep_logs" ("user_id", "sleep_date", "sleep_start", "sleep_end", "duration_minutes", "quality", "notes", "id", "created_at", "updated_at") VALUES ('db1cc6ff-06e6-4f5f-bc33-c72df37c5fbc', '2026-11-20', '2026-11-20T15:00:00+00:00', '2026-11-21T00:20:00+00:00', 560, 'cukup', NULL, '8f5fecfe-751a-4c37-a893-3b66f4c77b6a', '2026-11-21T12:14:52.573534+00:00', '2026-11-21T12:14:52.573534+00:00');
INSERT INTO "sleep_logs" ("user_id", "sleep_date", "sleep_start", "sleep_end", "duration_minutes", "quality", "notes", "id", "created_at", "updated_at") VALUES ('77413fbf-d0fc-45a9-b9cd-db309a78eeef', '2026-11-28', '2026-11-28T14:30:00+00:00', '2026-11-28T22:30:00+00:00', 480, 'baik', NULL, 'be18e1f8-42c3-4c67-959c-cb21e0a2faf3', '2026-11-29T09:33:07.218719+00:00', '2026-11-29T09:33:07.218719+00:00');
INSERT INTO "sleep_logs" ("user_id", "sleep_date", "sleep_start", "sleep_end", "duration_minutes", "quality", "notes", "id", "created_at", "updated_at") VALUES ('77413fbf-d0fc-45a9-b9cd-db309a78eeef', '2026-11-30', '2026-11-29T16:30:00+00:00', '2026-11-29T22:30:00+00:00', 360, 'buruk', NULL, '8d55f623-56d1-471d-933c-2d3794eb036f', '2026-11-29T16:42:49.018931+00:00', '2026-11-29T16:42:49.018931+00:00');

-- Data tabel: targets (10 baris)
INSERT INTO "targets" ("user_id", "template_id", "name", "description", "category", "target_value", "unit", "frequency", "start_date", "end_date", "status", "id", "created_at", "updated_at") VALUES ('77413fbf-d0fc-45a9-b9cd-db309a78eeef', '4625c159-9c1a-4b36-98b6-ce4d25480cb6', 'Latihan Intens 300 Menit per Minggu', 'Latihan intensitas tinggi untuk meningkatkan stamina.', 'aktivitas', 300.00, 'menit', 'mingguan', '2026-10-29', '2026-11-11', 'terlewat', '952c6158-5ec1-427c-aaa1-5a77dea4090f', '2026-10-28T17:56:46.194103+00:00', '2026-11-18T06:19:15.078902+00:00');
INSERT INTO "targets" ("user_id", "template_id", "name", "description", "category", "target_value", "unit", "frequency", "start_date", "end_date", "status", "id", "created_at", "updated_at") VALUES ('77413fbf-d0fc-45a9-b9cd-db309a78eeef', NULL, 'keliling unhas', NULL, 'aktivitas', 30.00, 'menit', 'harian', '2026-10-29', '2026-11-04', 'terlewat', 'baa349fb-8bf5-4406-bb41-84998bb95fc3', '2026-10-28T17:57:46.460836+00:00', '2026-11-18T06:19:15.078902+00:00');
INSERT INTO "targets" ("user_id", "template_id", "name", "description", "category", "target_value", "unit", "frequency", "start_date", "end_date", "status", "id", "created_at", "updated_at") VALUES ('f3a3818f-1d7a-4cd2-89dc-bbb8e2e5f7bc', NULL, 'Minum air 8 liter, lari 50 menit', 'Menjaga kebugaran', 'air', 2000.00, 'ml', 'mingguan', '2026-11-01', '2026-11-03', 'draft', '4ccff8aa-0450-4057-b6c4-dc991e4f30cb', '2026-10-28T19:09:06.135115+00:00', '2026-10-28T19:09:06.135115+00:00');
INSERT INTO "targets" ("user_id", "template_id", "name", "description", "category", "target_value", "unit", "frequency", "start_date", "end_date", "status", "id", "created_at", "updated_at") VALUES ('c1d2c1f3-ae9b-4912-a786-f6cd2c3a608a', NULL, 'Minum air 20 gelas', NULL, 'air', 2000.00, 'ml', 'harian', '2026-11-11', '2026-11-11', 'selesai', '45ee2ac3-7b1c-4911-8d24-38ef57e5e7d9', '2026-11-11T11:25:10.911358+00:00', '2026-11-11T11:33:41.654463+00:00');
INSERT INTO "targets" ("user_id", "template_id", "name", "description", "category", "target_value", "unit", "frequency", "start_date", "end_date", "status", "id", "created_at", "updated_at") VALUES ('db1cc6ff-06e6-4f5f-bc33-c72df37c5fbc', NULL, 'Jalan Kaki', NULL, 'aktivitas', 30.00, 'menit', 'harian', '2026-11-21', '2026-11-27', 'aktif', '3b531fdf-c2fc-4850-9257-94c04b884912', '2026-11-21T12:15:48.226043+00:00', '2026-11-21T12:15:48.226043+00:00');
INSERT INTO "targets" ("user_id", "template_id", "name", "description", "category", "target_value", "unit", "frequency", "start_date", "end_date", "status", "id", "created_at", "updated_at") VALUES ('db1cc6ff-06e6-4f5f-bc33-c72df37c5fbc', '3aa7f817-f440-494e-a3b8-503eac2b23e7', 'Minum Air 2 Liter', 'Minum 2 liter air putih setiap hari.', 'air', 2000.00, 'ml', 'harian', '2026-11-21', '2026-12-20', 'aktif', 'c7762c90-5e4f-4f81-b899-9871c837330a', '2026-11-21T12:16:01.438114+00:00', '2026-11-21T12:24:35.802541+00:00');
INSERT INTO "targets" ("user_id", "template_id", "name", "description", "category", "target_value", "unit", "frequency", "start_date", "end_date", "status", "id", "created_at", "updated_at") VALUES ('db1cc6ff-06e6-4f5f-bc33-c72df37c5fbc', 'a24074dd-e056-4010-be01-d5f4ed4eb828', 'Tidur Teratur 8 Jam', 'Tidur 8 jam setiap malam untuk pemulihan optimal.', 'tidur', 480.00, 'menit', 'harian', '2026-11-21', '2026-11-27', 'aktif', 'a1c40539-9f2a-4d67-804d-3f6f66646c40', '2026-11-21T12:29:02.781278+00:00', '2026-11-21T12:29:02.781278+00:00');
INSERT INTO "targets" ("user_id", "template_id", "name", "description", "category", "target_value", "unit", "frequency", "start_date", "end_date", "status", "id", "created_at", "updated_at") VALUES ('77413fbf-d0fc-45a9-b9cd-db309a78eeef', NULL, 'MINUM 1 TOREN', NULL, 'air', 2000.00, 'ml', 'harian', '2026-11-30', '2026-12-06', 'aktif', '2591ca45-a35c-442d-a3c5-9e3d15b36cfc', '2026-11-29T16:44:08.968990+00:00', '2026-11-29T16:44:08.968990+00:00');
INSERT INTO "targets" ("user_id", "template_id", "name", "description", "category", "target_value", "unit", "frequency", "start_date", "end_date", "status", "id", "created_at", "updated_at") VALUES ('77413fbf-d0fc-45a9-b9cd-db309a78eeef', 'a06d98fb-9f81-49ba-85e9-e908b8e39496', 'Tidur Cukup 7 Jam', 'Tidur minimal 7 jam setiap malam.', 'tidur', 420.00, 'menit', 'harian', '2026-11-30', '2026-12-06', 'aktif', '8c20848b-f279-40dd-b239-4a0c6567130d', '2026-11-29T16:44:32.142123+00:00', '2026-11-29T16:44:32.142123+00:00');
INSERT INTO "targets" ("user_id", "template_id", "name", "description", "category", "target_value", "unit", "frequency", "start_date", "end_date", "status", "id", "created_at", "updated_at") VALUES ('77413fbf-d0fc-45a9-b9cd-db309a78eeef', '3aa7f817-f440-494e-a3b8-503eac2b23e7', 'Hidrasi Seimbang 2 Liter', 'Minum air 2.000 ml per hari untuk menjaga hidrasi dan konsentrasi.', 'air', 2000.00, 'ml', 'harian', '2026-12-01', '2026-12-07', 'aktif', '82f45750-7ada-46f2-92dc-9cde069b9af2', '2026-11-29T16:47:30.412521+00:00', '2026-12-05T07:57:53.185918+00:00');

-- Data tabel: user_badges (2 baris)
INSERT INTO "user_badges" ("user_id", "badge_id", "earned_at", "id") VALUES ('db1cc6ff-06e6-4f5f-bc33-c72df37c5fbc', '66d765f3-fe70-4d2c-a893-980dc39284a7', '2026-11-21T12:34:54.763555+00:00', 'd69e2ecf-dd86-4886-a821-088b5f28f3cc');
INSERT INTO "user_badges" ("user_id", "badge_id", "earned_at", "id") VALUES ('77413fbf-d0fc-45a9-b9cd-db309a78eeef', '66d765f3-fe70-4d2c-a893-980dc39284a7', '2026-11-29T09:31:18.685900+00:00', 'd6f4a657-a3ac-430a-b316-ecb895e01cdd');

-- Data tabel: water_logs (34 baris)
INSERT INTO "water_logs" ("user_id", "log_date", "log_time", "amount", "unit", "notes", "id", "created_at", "updated_at") VALUES ('77413fbf-d0fc-45a9-b9cd-db309a78eeef', '2026-10-29', '01:53:02', 250.00, 'ml', 'Catat cepat dari Dashboard', '73b4d511-5e10-4698-9025-07d2664be1b3', '2026-10-28T17:53:03.485981+00:00', '2026-10-28T17:53:03.485981+00:00');
INSERT INTO "water_logs" ("user_id", "log_date", "log_time", "amount", "unit", "notes", "id", "created_at", "updated_at") VALUES ('77413fbf-d0fc-45a9-b9cd-db309a78eeef', '2026-10-29', '01:53:16', 250.00, 'ml', 'Catat cepat dari Dashboard', '1e7a1bbf-e4b1-4909-969c-e0602a1e06e6', '2026-10-28T17:53:16.690084+00:00', '2026-10-28T17:53:16.690084+00:00');
INSERT INTO "water_logs" ("user_id", "log_date", "log_time", "amount", "unit", "notes", "id", "created_at", "updated_at") VALUES ('77413fbf-d0fc-45a9-b9cd-db309a78eeef', '2026-10-29', '01:53:25', 250.00, 'ml', 'Catat cepat dari Dashboard', '923f73da-39b3-4778-9abb-ff907dc60327', '2026-10-28T17:53:25.693552+00:00', '2026-10-28T17:53:25.693552+00:00');
INSERT INTO "water_logs" ("user_id", "log_date", "log_time", "amount", "unit", "notes", "id", "created_at", "updated_at") VALUES ('f3a3818f-1d7a-4cd2-89dc-bbb8e2e5f7bc', '2026-10-29', '03:05:16', 250.00, 'ml', 'Catat cepat dari Dashboard', 'd7a73afc-70d4-41a9-9ea2-ec3c025db8d7', '2026-10-28T19:05:16.334170+00:00', '2026-10-28T19:05:16.334170+00:00');
INSERT INTO "water_logs" ("user_id", "log_date", "log_time", "amount", "unit", "notes", "id", "created_at", "updated_at") VALUES ('f3a3818f-1d7a-4cd2-89dc-bbb8e2e5f7bc', '2026-10-29', '03:06:50', 250.00, 'ml', 'Dicatat via Catat Cepat Cerdas', '8919d840-10ee-4e51-911e-415f2a6124be', '2026-10-28T19:06:50.886861+00:00', '2026-10-28T19:06:50.886861+00:00');
INSERT INTO "water_logs" ("user_id", "log_date", "log_time", "amount", "unit", "notes", "id", "created_at", "updated_at") VALUES ('f3a3818f-1d7a-4cd2-89dc-bbb8e2e5f7bc', '2026-10-29', '03:07:25', 500.00, 'ml', 'Dicatat via Catat Cepat Cerdas', 'f7e0a484-ea05-4c24-8193-c16d8820817c', '2026-10-28T19:07:25.538736+00:00', '2026-10-28T19:07:25.538736+00:00');
INSERT INTO "water_logs" ("user_id", "log_date", "log_time", "amount", "unit", "notes", "id", "created_at", "updated_at") VALUES ('f3a3818f-1d7a-4cd2-89dc-bbb8e2e5f7bc', '2026-10-29', '03:09:53', 250.00, 'ml', NULL, '39c1bee2-2726-49c3-850c-8f160e2d7210', '2026-10-28T19:09:58.905789+00:00', '2026-10-28T19:09:58.905789+00:00');
INSERT INTO "water_logs" ("user_id", "log_date", "log_time", "amount", "unit", "notes", "id", "created_at", "updated_at") VALUES ('77413fbf-d0fc-45a9-b9cd-db309a78eeef', '2026-10-29', '07:52:10', 250.00, 'ml', NULL, 'a14beefe-0a77-4fd1-8809-b4e691a7139f', '2026-10-28T23:52:10.946333+00:00', '2026-10-28T23:52:10.946333+00:00');
INSERT INTO "water_logs" ("user_id", "log_date", "log_time", "amount", "unit", "notes", "id", "created_at", "updated_at") VALUES ('c1d2c1f3-ae9b-4912-a786-f6cd2c3a608a', '2026-11-11', '18:34:23', 250.00, 'ml', 'Catat cepat dari Dashboard', 'ef5c00e4-a175-423d-8708-a4a2c8d53b35', '2026-11-11T10:34:24.399204+00:00', '2026-11-11T10:34:24.399204+00:00');
INSERT INTO "water_logs" ("user_id", "log_date", "log_time", "amount", "unit", "notes", "id", "created_at", "updated_at") VALUES ('c1d2c1f3-ae9b-4912-a786-f6cd2c3a608a', '2026-11-11', '19:33:20', 500.00, 'ml', 'Catat cepat dari Dashboard', '2a413b18-f7e7-4090-83fd-6e2abaa98b23', '2026-11-11T11:33:21.269538+00:00', '2026-11-11T11:33:21.269538+00:00');
INSERT INTO "water_logs" ("user_id", "log_date", "log_time", "amount", "unit", "notes", "id", "created_at", "updated_at") VALUES ('c1d2c1f3-ae9b-4912-a786-f6cd2c3a608a', '2026-11-11', '19:33:25', 500.00, 'ml', 'Catat cepat dari Dashboard', 'ce9bcd08-4955-4369-a09f-befa6480e893', '2026-11-11T11:33:26.483815+00:00', '2026-11-11T11:33:26.483815+00:00');
INSERT INTO "water_logs" ("user_id", "log_date", "log_time", "amount", "unit", "notes", "id", "created_at", "updated_at") VALUES ('c1d2c1f3-ae9b-4912-a786-f6cd2c3a608a', '2026-11-11', '19:33:37', 500.00, 'ml', 'Catat cepat dari Dashboard', 'c9137313-f612-494e-9b98-82b06f9aa4f6', '2026-11-11T11:33:38.486394+00:00', '2026-11-11T11:33:38.486394+00:00');
INSERT INTO "water_logs" ("user_id", "log_date", "log_time", "amount", "unit", "notes", "id", "created_at", "updated_at") VALUES ('c1d2c1f3-ae9b-4912-a786-f6cd2c3a608a', '2026-11-11', '19:33:40', 250.00, 'ml', 'Catat cepat dari Dashboard', 'ef90f066-7faf-4019-b971-fb2a9f595c6d', '2026-11-11T11:33:41.654463+00:00', '2026-11-11T11:33:41.654463+00:00');
INSERT INTO "water_logs" ("user_id", "log_date", "log_time", "amount", "unit", "notes", "id", "created_at", "updated_at") VALUES ('77413fbf-d0fc-45a9-b9cd-db309a78eeef', '2026-11-18', '14:38:08', 500.00, 'ml', 'Catat cepat dari Dashboard', 'e1039f75-dbbb-4480-9939-fbee0022ccc7', '2026-11-18T06:38:09.041810+00:00', '2026-11-18T06:38:09.041810+00:00');
INSERT INTO "water_logs" ("user_id", "log_date", "log_time", "amount", "unit", "notes", "id", "created_at", "updated_at") VALUES ('77413fbf-d0fc-45a9-b9cd-db309a78eeef', '2026-11-18', '14:38:22', 500.00, 'ml', 'Catat cepat dari Dashboard', '2041edab-5a64-4ede-abbf-7819be09a7e4', '2026-11-18T06:38:22.964159+00:00', '2026-11-18T06:38:22.964159+00:00');
INSERT INTO "water_logs" ("user_id", "log_date", "log_time", "amount", "unit", "notes", "id", "created_at", "updated_at") VALUES ('77413fbf-d0fc-45a9-b9cd-db309a78eeef', '2026-11-18', '14:39:04', 1.00, 'l', NULL, '70cb04b7-28b5-4b42-9ed7-6a74c5f04a1b', '2026-11-18T06:39:04.825007+00:00', '2026-11-18T06:39:04.825007+00:00');
INSERT INTO "water_logs" ("user_id", "log_date", "log_time", "amount", "unit", "notes", "id", "created_at", "updated_at") VALUES ('985120ac-3841-4a72-8229-b6c5a4990081', '2026-11-19', '09:04:41', 250.00, 'ml', 'Catat cepat dari Dashboard', 'b26a79d0-78a5-4318-b040-5a2cd0e1eeff', '2026-11-19T01:04:42.683490+00:00', '2026-11-19T01:04:42.683490+00:00');
INSERT INTO "water_logs" ("user_id", "log_date", "log_time", "amount", "unit", "notes", "id", "created_at", "updated_at") VALUES ('985120ac-3841-4a72-8229-b6c5a4990081', '2026-11-19', '09:05:32', 500.00, 'ml', 'Catat cepat dari Dashboard', 'cd70f345-193a-4f4c-b548-bb474c88e25e', '2026-11-19T01:05:34.372551+00:00', '2026-11-19T01:05:34.372551+00:00');
INSERT INTO "water_logs" ("user_id", "log_date", "log_time", "amount", "unit", "notes", "id", "created_at", "updated_at") VALUES ('985120ac-3841-4a72-8229-b6c5a4990081', '2026-11-19', '09:05:35', 500.00, 'ml', 'Catat cepat dari Dashboard', '603501e6-ac5a-477d-bd04-5b02035fb150', '2026-11-19T01:05:36.652367+00:00', '2026-11-19T01:05:36.652367+00:00');
INSERT INTO "water_logs" ("user_id", "log_date", "log_time", "amount", "unit", "notes", "id", "created_at", "updated_at") VALUES ('985120ac-3841-4a72-8229-b6c5a4990081', '2026-11-19', '09:05:36', 500.00, 'ml', 'Catat cepat dari Dashboard', 'c6627bcd-8066-4831-a2f0-d1b77275198b', '2026-11-19T01:05:38.232328+00:00', '2026-11-19T01:05:38.232328+00:00');
INSERT INTO "water_logs" ("user_id", "log_date", "log_time", "amount", "unit", "notes", "id", "created_at", "updated_at") VALUES ('985120ac-3841-4a72-8229-b6c5a4990081', '2026-11-19', '09:05:39', 250.00, 'ml', 'Catat cepat dari Dashboard', '8a17a277-e8f8-4a02-99f8-3c64604a164e', '2026-11-19T01:05:40.605233+00:00', '2026-11-19T01:05:40.605233+00:00');
INSERT INTO "water_logs" ("user_id", "log_date", "log_time", "amount", "unit", "notes", "id", "created_at", "updated_at") VALUES ('db1cc6ff-06e6-4f5f-bc33-c72df37c5fbc', '2026-11-21', '20:14:19', 500.00, 'ml', 'Catat cepat dari Dashboard', '125dd14f-6e56-44d2-9eb8-3b5e32b096b6', '2026-11-21T12:14:19.815649+00:00', '2026-11-21T12:14:19.815649+00:00');
INSERT INTO "water_logs" ("user_id", "log_date", "log_time", "amount", "unit", "notes", "id", "created_at", "updated_at") VALUES ('db1cc6ff-06e6-4f5f-bc33-c72df37c5fbc', '2026-11-21', '20:34:54', 250.00, 'ml', NULL, '3fed6c0e-af3e-4ff7-bdd3-590efc3aa3de', '2026-11-21T12:34:54.763555+00:00', '2026-11-21T12:34:54.763555+00:00');
INSERT INTO "water_logs" ("user_id", "log_date", "log_time", "amount", "unit", "notes", "id", "created_at", "updated_at") VALUES ('db1cc6ff-06e6-4f5f-bc33-c72df37c5fbc', '2026-11-21', '20:46:23', 250.00, 'ml', 'Dicatat via Catat Cepat', '51fcbf0c-c9aa-49cd-ba6d-037cfed5357a', '2026-11-21T12:46:23.790398+00:00', '2026-11-21T12:46:23.790398+00:00');
INSERT INTO "water_logs" ("user_id", "log_date", "log_time", "amount", "unit", "notes", "id", "created_at", "updated_at") VALUES ('db1cc6ff-06e6-4f5f-bc33-c72df37c5fbc', '2026-11-21', '20:46:28', 500.00, 'ml', 'Dicatat via Catat Cepat', '358fff3d-4bee-4593-b672-b3761b6fcefe', '2026-11-21T12:46:28.186007+00:00', '2026-11-21T12:46:28.186007+00:00');
INSERT INTO "water_logs" ("user_id", "log_date", "log_time", "amount", "unit", "notes", "id", "created_at", "updated_at") VALUES ('db1cc6ff-06e6-4f5f-bc33-c72df37c5fbc', '2026-11-21', '20:46:32', 200.00, 'ml', 'Dicatat via Catat Cepat', '71c752b5-465e-4c0f-b3f6-8d362ce64852', '2026-11-21T12:46:32.359536+00:00', '2026-11-21T12:46:32.359536+00:00');
INSERT INTO "water_logs" ("user_id", "log_date", "log_time", "amount", "unit", "notes", "id", "created_at", "updated_at") VALUES ('db1cc6ff-06e6-4f5f-bc33-c72df37c5fbc', '2026-11-21', '20:46:34', 200.00, 'ml', 'Dicatat via Catat Cepat', '418196cd-2239-472b-afc3-e32ffc782afc', '2026-11-21T12:46:35.123232+00:00', '2026-11-21T12:46:35.123232+00:00');
INSERT INTO "water_logs" ("user_id", "log_date", "log_time", "amount", "unit", "notes", "id", "created_at", "updated_at") VALUES ('db1cc6ff-06e6-4f5f-bc33-c72df37c5fbc', '2026-11-21', '20:46:37', 200.00, 'ml', 'Dicatat via Catat Cepat', 'ba23e572-faac-4ef2-aecf-80665d33c588', '2026-11-21T12:46:37.142684+00:00', '2026-11-21T12:46:37.142684+00:00');
INSERT INTO "water_logs" ("user_id", "log_date", "log_time", "amount", "unit", "notes", "id", "created_at", "updated_at") VALUES ('77413fbf-d0fc-45a9-b9cd-db309a78eeef', '2026-11-29', '17:31:17', 250.00, 'ml', NULL, 'c5dc53d3-5837-4a60-9588-581b3a96a4e1', '2026-11-29T09:31:18.685900+00:00', '2026-11-29T09:31:18.685900+00:00');
INSERT INTO "water_logs" ("user_id", "log_date", "log_time", "amount", "unit", "notes", "id", "created_at", "updated_at") VALUES ('77413fbf-d0fc-45a9-b9cd-db309a78eeef', '2026-11-29', '17:31:43', 500.00, 'ml', 'Catat cepat dari Dashboard', '4e44abdb-c8ad-4d6e-bed3-915d631060c7', '2026-11-29T09:31:43.890328+00:00', '2026-11-29T09:31:43.890328+00:00');
INSERT INTO "water_logs" ("user_id", "log_date", "log_time", "amount", "unit", "notes", "id", "created_at", "updated_at") VALUES ('77413fbf-d0fc-45a9-b9cd-db309a78eeef', '2026-11-30', '00:42:17', 500.00, 'ml', 'Catat cepat dari Dashboard', 'fad5ab25-f523-4c83-b111-10e1e0def9b0', '2026-11-29T16:42:17.919222+00:00', '2026-11-29T16:42:17.919222+00:00');
INSERT INTO "water_logs" ("user_id", "log_date", "log_time", "amount", "unit", "notes", "id", "created_at", "updated_at") VALUES ('77413fbf-d0fc-45a9-b9cd-db309a78eeef', '2026-11-30', '00:43:11', 500.00, 'ml', 'Dicatat via Catat Cepat', 'bf5de5d6-b746-439f-acaf-4a3835e1225a', '2026-11-29T16:43:11.280725+00:00', '2026-11-29T16:43:11.280725+00:00');
INSERT INTO "water_logs" ("user_id", "log_date", "log_time", "amount", "unit", "notes", "id", "created_at", "updated_at") VALUES ('77413fbf-d0fc-45a9-b9cd-db309a78eeef', '2026-12-05', '19:12:52', 500.00, 'ml', 'Catat cepat dari Dashboard', 'fb2f8267-3fac-4bcd-ac46-e9937551779f', '2026-12-05T11:12:51.747468+00:00', '2026-12-05T11:12:51.747468+00:00');
INSERT INTO "water_logs" ("user_id", "log_date", "log_time", "amount", "unit", "notes", "id", "created_at", "updated_at") VALUES ('77413fbf-d0fc-45a9-b9cd-db309a78eeef', '2026-12-06', '09:22:18', 500.00, 'ml', 'Catat cepat dari Dashboard', '27d63020-e2cb-4ada-a45d-ad6cc92bf72a', '2026-12-06T01:22:18.915419+00:00', '2026-12-06T01:22:18.915419+00:00');

COMMIT;
