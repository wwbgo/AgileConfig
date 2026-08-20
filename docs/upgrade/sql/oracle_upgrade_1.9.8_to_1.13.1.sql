-- AgileConfig database upgrade: 1.9.8 -> 1.13.1
-- Database: Oracle
--
-- Important:
-- 1. Back up the target schema before running this script.
-- 2. Stop all AgileConfig server nodes.
-- 3. Run this script once.
-- 4. Start the new version. The admin console will seed built-in RBAC
--    functions/roles on startup after the missing tables exist.
--
-- Oracle folds unquoted identifiers to upper case. The unquoted names below
-- therefore match the AGC_* tables created by AgileConfig.

-- Preserve the old application administrator id as the new creator id.
-- The old app_admin column is intentionally kept for rollback and audit.
ALTER TABLE agc_app
    ADD creator NVARCHAR2(36);

UPDATE agc_app
SET creator = app_admin
WHERE app_admin IS NOT NULL
  AND app_admin <> '';

-- Migrate agc_user_role from the old integer Role enum to string role_id.
-- 0 = SuperAdmin, 1 = Admin, 2 = NormalUser/Operator.
ALTER TABLE agc_user_role
    ADD role_id NVARCHAR2(64);

UPDATE agc_user_role
SET role_id = CASE role
    WHEN 0 THEN '00000000-0000-0000-0000-000000000001'
    WHEN 1 THEN '00000000-0000-0000-0000-000000000002'
    WHEN 2 THEN '00000000-0000-0000-0000-000000000003'
    ELSE NULL
END;

-- Verify no unmapped legacy roles remain before dropping the old column.
-- The expected count is 0.
-- SELECT COUNT(*) FROM agc_user_role WHERE role_id IS NULL;

ALTER TABLE agc_user_role
    DROP COLUMN role;

-- New RBAC tables used by 1.11.1 and later.
CREATE TABLE agc_role (
    name NVARCHAR2(128),
    description NVARCHAR2(512),
    is_system NUMBER(1, 0) NOT NULL,
    create_time TIMESTAMP(6) NOT NULL,
    update_time TIMESTAMP(6),
    id NVARCHAR2(64) NOT NULL,
    CONSTRAINT agc_role_pk PRIMARY KEY (id)
);

CREATE TABLE agc_function (
    code NVARCHAR2(64),
    name NVARCHAR2(128),
    description NVARCHAR2(512),
    category NVARCHAR2(64),
    sort_index NUMBER(10, 0) NOT NULL,
    create_time TIMESTAMP(6) NOT NULL,
    update_time TIMESTAMP(6),
    id NVARCHAR2(64) NOT NULL,
    CONSTRAINT agc_function_pk PRIMARY KEY (id)
);

CREATE TABLE agc_role_function (
    role_id NVARCHAR2(64),
    function_id NVARCHAR2(64),
    create_time TIMESTAMP(6) NOT NULL,
    id NVARCHAR2(36) NOT NULL,
    CONSTRAINT agc_role_function_pk PRIMARY KEY (id)
);
