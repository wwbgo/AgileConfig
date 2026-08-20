-- AgileConfig database upgrade: 1.9.8 -> 1.13.1
-- Database: SQLite
--
-- Important:
-- 1. Back up the SQLite database file before running this script.
-- 2. Stop all AgileConfig server nodes.
-- 3. Run this script once.
-- 4. Start the new version. The admin console will seed built-in RBAC
--    functions/roles on startup after the missing tables exist.

-- Preserve the old application administrator id as the new creator id.
-- The old app_admin column is intentionally kept for rollback and audit.
ALTER TABLE agc_app
    ADD COLUMN creator NVARCHAR(36);

UPDATE agc_app
SET creator = app_admin
WHERE app_admin IS NOT NULL
  AND app_admin <> '';

-- Rebuild agc_user_role with the new string role_id column while copying all
-- existing rows. This is more compatible across SQLite versions than relying
-- on ALTER TABLE DROP COLUMN.
CREATE TABLE IF NOT EXISTS agc_user_role_new (
    user_id NVARCHAR(50),
    role_id NVARCHAR(64),
    create_time DATETIME NOT NULL,
    id NVARCHAR(36) NOT NULL,
    PRIMARY KEY (id)
);

INSERT INTO agc_user_role_new (user_id, role_id, create_time, id)
SELECT
    user_id,
    CASE role
        WHEN 0 THEN '00000000-0000-0000-0000-000000000001'
        WHEN 1 THEN '00000000-0000-0000-0000-000000000002'
        WHEN 2 THEN '00000000-0000-0000-0000-000000000003'
        ELSE NULL
    END,
    create_time,
    id
FROM agc_user_role;

DROP TABLE agc_user_role;
ALTER TABLE agc_user_role_new RENAME TO agc_user_role;

-- New RBAC tables used by 1.11.1 and later.
CREATE TABLE IF NOT EXISTS agc_role (
    name NVARCHAR(128),
    description NVARCHAR(512),
    is_system BOOLEAN NOT NULL,
    create_time DATETIME NOT NULL,
    update_time DATETIME,
    id NVARCHAR(64) NOT NULL,
    PRIMARY KEY (id)
);

CREATE TABLE IF NOT EXISTS agc_function (
    code NVARCHAR(64),
    name NVARCHAR(128),
    description NVARCHAR(512),
    category NVARCHAR(64),
    sort_index INTEGER NOT NULL,
    create_time DATETIME NOT NULL,
    update_time DATETIME,
    id NVARCHAR(64) NOT NULL,
    PRIMARY KEY (id)
);

CREATE TABLE IF NOT EXISTS agc_role_function (
    role_id NVARCHAR(64),
    function_id NVARCHAR(64),
    create_time DATETIME NOT NULL,
    id NVARCHAR(36) NOT NULL,
    PRIMARY KEY (id)
);
