-- AgileConfig database upgrade: 1.9.8 -> 1.13.1
-- Database: MySQL
--
-- Important:
-- 1. Back up the target database before running this script.
-- 2. Stop all AgileConfig server nodes.
-- 3. Run this script once.
-- 4. Start the new version. The admin console will seed built-in RBAC
--    functions/roles on startup after the missing tables exist.

-- Preserve the old application administrator id as the new creator id.
-- The old app_admin column is intentionally kept for rollback and audit.
ALTER TABLE agc_app
    ADD COLUMN creator VARCHAR(36) NULL AFTER app_admin;

UPDATE agc_app
SET creator = app_admin
WHERE app_admin IS NOT NULL
  AND app_admin <> '';

-- Migrate agc_user_role from the old integer Role enum to string role_id.
-- 0 = SuperAdmin, 1 = Admin, 2 = NormalUser/Operator.
ALTER TABLE agc_user_role
    ADD COLUMN role_id VARCHAR(64) NULL AFTER user_id;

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
CREATE TABLE IF NOT EXISTS agc_role (
    name VARCHAR(128) NULL,
    description VARCHAR(512) NULL,
    is_system TINYINT(1) NOT NULL,
    create_time DATETIME(3) NOT NULL,
    update_time DATETIME(3) NULL,
    id VARCHAR(64) NOT NULL,
    PRIMARY KEY (id)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

CREATE TABLE IF NOT EXISTS agc_function (
    code VARCHAR(64) NULL,
    name VARCHAR(128) NULL,
    description VARCHAR(512) NULL,
    category VARCHAR(64) NULL,
    sort_index INT NOT NULL,
    create_time DATETIME(3) NOT NULL,
    update_time DATETIME(3) NULL,
    id VARCHAR(64) NOT NULL,
    PRIMARY KEY (id)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

CREATE TABLE IF NOT EXISTS agc_role_function (
    role_id VARCHAR(64) NULL,
    function_id VARCHAR(64) NULL,
    create_time DATETIME(3) NOT NULL,
    id VARCHAR(36) NOT NULL,
    PRIMARY KEY (id)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;
