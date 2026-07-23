-- =====================================================================
-- AI-Based Smart Monkey Detection and Repellent System
-- PostgreSQL Database Schema
--
-- This file is the canonical DDL for the system. It is kept in sync with
-- the SQLAlchemy models in backend/app/models/. In normal development you
-- do NOT need to run this file by hand — `flask db upgrade` (Alembic
-- migrations) creates/updates the schema, and `flask --app run.py seed`
-- inserts the rows below (roles, default settings, super admin).
-- This .sql file exists so the database can also be provisioned directly,
-- reviewed by a DBA, or restored during disaster recovery.
--
-- Usage:
--   createdb monkey_detection_db
--   psql monkey_detection_db -f database/schema.sql
-- =====================================================================

BEGIN;

-- ---------------------------------------------------------------------
-- 1. ROLES  (Super Admin / Admin / Farmer)
-- ---------------------------------------------------------------------
CREATE TABLE roles (
    id           SERIAL PRIMARY KEY,
    name         VARCHAR(30)  NOT NULL UNIQUE,
    description  VARCHAR(255),
    created_at   TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at   TIMESTAMPTZ  NOT NULL DEFAULT now()
);

-- ---------------------------------------------------------------------
-- 2. USERS  (base account for every role)
-- ---------------------------------------------------------------------
CREATE TABLE users (
    id                   SERIAL PRIMARY KEY,
    public_id            VARCHAR(20) UNIQUE,
    role_id              INTEGER NOT NULL REFERENCES roles(id),
    full_name            VARCHAR(120) NOT NULL,
    username             VARCHAR(60)  NOT NULL UNIQUE,
    email                VARCHAR(120) UNIQUE,
    phone_number         VARCHAR(20)  UNIQUE,
    password_hash        VARCHAR(255) NOT NULL,
    status               VARCHAR(20)  NOT NULL DEFAULT 'active'
                         CHECK (status IN ('active', 'pending', 'rejected', 'disabled')),
    is_email_verified    BOOLEAN NOT NULL DEFAULT false,
    last_login_at        TIMESTAMPTZ,
    preferred_language   VARCHAR(10) NOT NULL DEFAULT 'en',
    created_at           TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at           TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX ix_users_username ON users (username);
CREATE INDEX ix_users_role_id ON users (role_id);

-- ---------------------------------------------------------------------
-- 3. FARMERS  (profile + registration approval workflow)
-- ---------------------------------------------------------------------
CREATE TABLE farmers (
    id                 SERIAL PRIMARY KEY,
    public_id          VARCHAR(20) UNIQUE,
    user_id            INTEGER NOT NULL UNIQUE REFERENCES users(id) ON DELETE CASCADE,
    farm_name          VARCHAR(150) NOT NULL,
    address            VARCHAR(255),
    province           VARCHAR(80),
    district           VARCHAR(80),
    municipality       VARCHAR(80),
    ward               VARCHAR(10),
    status             VARCHAR(20) NOT NULL DEFAULT 'pending'
                       CHECK (status IN ('pending', 'approved', 'rejected')),
    approved_by        INTEGER REFERENCES users(id),
    approved_at        TIMESTAMPTZ,
    rejection_reason   VARCHAR(255),
    created_at         TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at         TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX ix_farmers_status ON farmers (status);

CREATE TABLE farmer_phones (
    id            SERIAL PRIMARY KEY,
    farmer_id     INTEGER NOT NULL REFERENCES farmers(id) ON DELETE CASCADE,
    phone_number  VARCHAR(20) NOT NULL,
    label         VARCHAR(50),
    is_active     BOOLEAN NOT NULL DEFAULT true,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT uq_farmer_phone UNIQUE (farmer_id, phone_number)
);

CREATE TABLE telegram_subscribers (
    id          SERIAL PRIMARY KEY,
    farmer_id   INTEGER REFERENCES farmers(id) ON DELETE CASCADE,  -- NULL = global/admin subscriber
    chat_id     VARCHAR(50) NOT NULL,
    chat_type   VARCHAR(20) NOT NULL DEFAULT 'user' CHECK (chat_type IN ('user', 'group')),
    label       VARCHAR(80),
    is_active   BOOLEAN NOT NULL DEFAULT true,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT uq_farmer_chat UNIQUE (farmer_id, chat_id)
);

-- ---------------------------------------------------------------------
-- 4. RASPBERRY PI DEVICES
-- ---------------------------------------------------------------------
CREATE TABLE devices (
    id                            SERIAL PRIMARY KEY,
    device_uid                    VARCHAR(40) NOT NULL UNIQUE,
    api_key                       VARCHAR(64) NOT NULL UNIQUE,
    name                          VARCHAR(100) NOT NULL,
    farmer_id                     INTEGER NOT NULL REFERENCES farmers(id) ON DELETE CASCADE,
    ip_address                    VARCHAR(45),
    firmware_version              VARCHAR(30),
    is_online                     BOOLEAN NOT NULL DEFAULT false,
    last_seen_at                  TIMESTAMPTZ,
    confidence_threshold          REAL NOT NULL DEFAULT 0.80 CHECK (confidence_threshold BETWEEN 0 AND 1),
    alarm_disappear_timeout_sec   INTEGER NOT NULL DEFAULT 3 CHECK (alarm_disappear_timeout_sec >= 0),
    alarm_source                  VARCHAR(30) NOT NULL DEFAULT 'raspberry_pi_speaker'
                                  CHECK (alarm_source IN ('raspberry_pi_speaker', 'bluetooth_speaker', 'mobile_alarm', 'both')),
    alarm_volume                  INTEGER NOT NULL DEFAULT 80 CHECK (alarm_volume BETWEEN 0 AND 100),
    latitude                      DOUBLE PRECISION,
    longitude                     DOUBLE PRECISION,
    is_active                     BOOLEAN NOT NULL DEFAULT true,
    created_at                    TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at                    TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX ix_devices_farmer_id ON devices (farmer_id);

-- ---------------------------------------------------------------------
-- 5. DETECTIONS, DETECTION IMAGES, DETECTION HISTORY
-- ---------------------------------------------------------------------
CREATE TABLE detections (
    id                      SERIAL PRIMARY KEY,
    public_id               VARCHAR(24) UNIQUE,
    device_id                INTEGER NOT NULL REFERENCES devices(id) ON DELETE CASCADE,
    farmer_id                INTEGER NOT NULL REFERENCES farmers(id) ON DELETE CASCADE,
    object_name              VARCHAR(50) NOT NULL DEFAULT 'monkey',
    confidence                REAL NOT NULL CHECK (confidence BETWEEN 0 AND 1),
    detection_date            DATE NOT NULL,
    detection_time            TIME NOT NULL,
    started_at                TIMESTAMPTZ NOT NULL,
    ended_at                  TIMESTAMPTZ,
    detection_duration_sec    INTEGER NOT NULL DEFAULT 0,
    alarm_status               VARCHAR(20) NOT NULL DEFAULT 'none' CHECK (alarm_status IN ('none', 'active', 'stopped')),
    sms_status                 VARCHAR(20) NOT NULL DEFAULT 'pending' CHECK (sms_status IN ('pending', 'sent', 'failed', 'disabled')),
    telegram_status            VARCHAR(20) NOT NULL DEFAULT 'pending' CHECK (telegram_status IN ('pending', 'sent', 'failed', 'disabled')),
    push_status                 VARCHAR(20) NOT NULL DEFAULT 'pending' CHECK (push_status IN ('pending', 'sent', 'failed', 'disabled')),
    cloud_backup_status         VARCHAR(20) NOT NULL DEFAULT 'pending' CHECK (cloud_backup_status IN ('pending', 'sent', 'failed', 'disabled')),
    latitude                    DOUBLE PRECISION,   -- reserved for future GPS-enabled devices
    longitude                   DOUBLE PRECISION,   -- reserved for future GPS-enabled devices
    created_at                  TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at                  TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX ix_detections_device_id ON detections (device_id);
CREATE INDEX ix_detections_farmer_id ON detections (farmer_id);
CREATE INDEX ix_detections_detection_date ON detections (detection_date);
CREATE INDEX ix_detections_public_id ON detections (public_id);
CREATE INDEX ix_detections_farmer_created ON detections (farmer_id, created_at DESC);

CREATE TABLE detection_images (
    id                 SERIAL PRIMARY KEY,
    detection_id       INTEGER NOT NULL REFERENCES detections(id) ON DELETE CASCADE,
    filename           VARCHAR(255) NOT NULL UNIQUE,  -- globally unique -> cache-busting guarantee
    local_path         VARCHAR(500) NOT NULL,
    cloud_image_url    VARCHAR(500),
    is_primary         BOOLEAN NOT NULL DEFAULT true,
    file_size_bytes    INTEGER,
    width              INTEGER,
    height             INTEGER,
    created_at         TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at         TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX ix_detection_images_detection_id ON detection_images (detection_id);

-- Append-only historical log. Never updated in place except to close out
-- duration/alarm_status, and never deleted when the live `detections` row
-- is deleted -- this is what keeps History/Reports intact permanently.
CREATE TABLE detection_history (
    id                        SERIAL PRIMARY KEY,
    detection_public_id       VARCHAR(24) NOT NULL UNIQUE,
    device_id                 INTEGER NOT NULL REFERENCES devices(id),
    farmer_id                 INTEGER NOT NULL REFERENCES farmers(id),
    object_name               VARCHAR(50),
    confidence                 REAL,
    image_filename              VARCHAR(255),
    detection_date              DATE NOT NULL,
    detection_time              TIME NOT NULL,
    detection_duration_sec      INTEGER NOT NULL DEFAULT 0,
    alarm_status                 VARCHAR(20),
    created_at                   TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at                   TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX ix_detection_history_date ON detection_history (detection_date);
CREATE INDEX ix_detection_history_farmer ON detection_history (farmer_id);

-- ---------------------------------------------------------------------
-- 6. NOTIFICATIONS / DEVICE TOKENS (push)
-- ---------------------------------------------------------------------
CREATE TABLE notifications (
    id             SERIAL PRIMARY KEY,
    user_id        INTEGER REFERENCES users(id) ON DELETE CASCADE,
    detection_id   INTEGER REFERENCES detections(id) ON DELETE SET NULL,
    type           VARCHAR(20) NOT NULL DEFAULT 'push' CHECK (type IN ('push', 'sms', 'telegram')),
    title          VARCHAR(150) NOT NULL,
    message        VARCHAR(500) NOT NULL,
    image_url      VARCHAR(500),
    is_read        BOOLEAN NOT NULL DEFAULT false,
    sent_at        TIMESTAMPTZ,
    created_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at     TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX ix_notifications_user_id ON notifications (user_id);

CREATE TABLE device_tokens (
    id          SERIAL PRIMARY KEY,
    user_id     INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    fcm_token   VARCHAR(255) NOT NULL,
    platform    VARCHAR(20) NOT NULL DEFAULT 'android',
    is_active   BOOLEAN NOT NULL DEFAULT true,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT uq_user_token UNIQUE (user_id, fcm_token)
);

-- ---------------------------------------------------------------------
-- 7. SMS / TELEGRAM / ALARM / AUDIT LOGS
-- ---------------------------------------------------------------------
CREATE TABLE sms_logs (
    id                   SERIAL PRIMARY KEY,
    detection_id         INTEGER REFERENCES detections(id) ON DELETE SET NULL,
    farmer_id            INTEGER REFERENCES farmers(id) ON DELETE SET NULL,
    phone_number         VARCHAR(20) NOT NULL,
    message              VARCHAR(500) NOT NULL,
    provider             VARCHAR(30) NOT NULL DEFAULT 'sparrow',
    status               VARCHAR(20) NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'sent', 'failed', 'disabled')),
    provider_response    TEXT,
    sent_at              TIMESTAMPTZ,
    created_at           TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at           TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX ix_sms_logs_detection_id ON sms_logs (detection_id);

CREATE TABLE telegram_logs (
    id                   SERIAL PRIMARY KEY,
    detection_id         INTEGER REFERENCES detections(id) ON DELETE SET NULL,
    farmer_id            INTEGER REFERENCES farmers(id) ON DELETE SET NULL,
    chat_id              VARCHAR(50) NOT NULL,
    message              VARCHAR(1000) NOT NULL,
    status               VARCHAR(20) NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'sent', 'failed', 'disabled')),
    provider_response    TEXT,
    sent_at              TIMESTAMPTZ,
    created_at           TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at           TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX ix_telegram_logs_detection_id ON telegram_logs (detection_id);

CREATE TABLE alarm_logs (
    id             SERIAL PRIMARY KEY,
    detection_id   INTEGER REFERENCES detections(id) ON DELETE SET NULL,
    device_id      INTEGER REFERENCES devices(id) ON DELETE SET NULL,
    source         VARCHAR(30) NOT NULL CHECK (source IN ('raspberry_pi_speaker', 'bluetooth_speaker', 'mobile_alarm', 'both')),
    status         VARCHAR(20) NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'stopped')),
    started_at     TIMESTAMPTZ NOT NULL,
    stopped_at     TIMESTAMPTZ,
    duration_sec   INTEGER NOT NULL DEFAULT 0,
    created_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at     TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX ix_alarm_logs_device_id ON alarm_logs (device_id);

CREATE TABLE audit_logs (
    id            SERIAL PRIMARY KEY,
    user_id       INTEGER REFERENCES users(id) ON DELETE SET NULL,
    action        VARCHAR(100) NOT NULL,
    entity_type   VARCHAR(50),
    entity_id     VARCHAR(50),
    details       JSONB,
    ip_address    VARCHAR(45),
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX ix_audit_logs_user_id ON audit_logs (user_id);
CREATE INDEX ix_audit_logs_created_at ON audit_logs (created_at DESC);

-- ---------------------------------------------------------------------
-- 8. ANALYTICS (daily rollups powering dashboards/charts)
-- ---------------------------------------------------------------------
CREATE TABLE analytics_daily (
    id                  SERIAL PRIMARY KEY,
    farmer_id           INTEGER NOT NULL REFERENCES farmers(id) ON DELETE CASCADE,
    device_id           INTEGER REFERENCES devices(id) ON DELETE SET NULL,
    date                DATE NOT NULL,
    total_detections    INTEGER NOT NULL DEFAULT 0,
    avg_confidence      REAL NOT NULL DEFAULT 0,
    max_confidence      REAL NOT NULL DEFAULT 0,
    peak_hour           SMALLINT CHECK (peak_hour BETWEEN 0 AND 23),
    total_alarm_sec     INTEGER NOT NULL DEFAULT 0,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT uq_farmer_device_date UNIQUE (farmer_id, device_id, date)
);
CREATE INDEX ix_analytics_daily_date ON analytics_daily (date);

-- ---------------------------------------------------------------------
-- 9. SETTINGS (global key-value config; farmer_id NULL = system-wide)
-- ---------------------------------------------------------------------
CREATE TABLE settings (
    id           SERIAL PRIMARY KEY,
    farmer_id    INTEGER REFERENCES farmers(id) ON DELETE CASCADE,
    key          VARCHAR(100) NOT NULL,
    value        TEXT,
    created_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT uq_farmer_setting_key UNIQUE (farmer_id, key)
);

-- ---------------------------------------------------------------------
-- 10. BACKUPS
-- ---------------------------------------------------------------------
CREATE TABLE backups (
    id              SERIAL PRIMARY KEY,
    type            VARCHAR(20) NOT NULL DEFAULT 'manual' CHECK (type IN ('manual', 'scheduled')),
    provider        VARCHAR(20) NOT NULL DEFAULT 's3' CHECK (provider IN ('s3', 'firebase')),
    scope           VARCHAR(30) NOT NULL DEFAULT 'full' CHECK (scope IN ('full', 'images', 'database', 'reports')),
    file_path       VARCHAR(500),
    remote_url      VARCHAR(500),
    status          VARCHAR(20) NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'success', 'failed')),
    size_bytes      BIGINT NOT NULL DEFAULT 0,
    error_message   TEXT,
    created_by      INTEGER REFERENCES users(id) ON DELETE SET NULL,
    completed_at    TIMESTAMPTZ,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT now()
);

COMMIT;

-- =====================================================================
-- SEED DATA
-- =====================================================================
BEGIN;

INSERT INTO roles (name, description) VALUES
    ('super_admin', 'Super Admin role'),
    ('admin', 'Admin role'),
    ('farmer', 'Farmer / Client role')
ON CONFLICT (name) DO NOTHING;

INSERT INTO settings (farmer_id, key, value) VALUES
    (NULL, 'sms_enabled', 'false'),
    (NULL, 'telegram_enabled', 'false'),
    (NULL, 'cloud_backup_enabled', 'false'),
    (NULL, 'cloud_backup_provider', 's3'),
    (NULL, 'default_confidence_threshold', '0.80'),
    (NULL, 'default_alarm_timeout_sec', '3'),
    (NULL, 'default_alarm_source', 'raspberry_pi_speaker'),
    (NULL, 'supported_languages', 'en,ne,mai')
ON CONFLICT (farmer_id, key) DO NOTHING;

-- NOTE: the initial Super Admin account is intentionally NOT seeded here
-- with a hard-coded password hash. Run `flask --app run.py seed` after
-- `psql -f schema.sql`, or set SEED_SUPERADMIN_* env vars — see
-- backend/.env.example and docs/DEPLOYMENT.md.

COMMIT;
