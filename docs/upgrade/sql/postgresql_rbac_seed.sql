-- PostgreSQL RBAC seed data for AgileConfig 1.13.1
-- Use this script when agc_role/agc_function/agc_role_function exist but are
-- empty or incomplete after the database upgrade.
--
-- Run with:
--   psql -h <host> -p 5432 -U <user> -d <database> \
--     -f docs/upgrade/sql/postgresql_rbac_seed.sql

\set ON_ERROR_STOP on

-- System roles
INSERT INTO agc_role (id, name, description, is_system, create_time, update_time)
VALUES
    ('00000000-0000-0000-0000-000000000001', 'Super Administrator', 'Super Administrator', true, CURRENT_TIMESTAMP, NULL),
    ('00000000-0000-0000-0000-000000000002', 'Administrator', 'Administrator', true, CURRENT_TIMESTAMP, NULL),
    ('00000000-0000-0000-0000-000000000003', 'Operator', 'Operator', true, CURRENT_TIMESTAMP, NULL)
ON CONFLICT (id) DO UPDATE
SET name = EXCLUDED.name,
    description = EXCLUDED.description,
    is_system = EXCLUDED.is_system,
    update_time = CURRENT_TIMESTAMP;

-- Built-in permission functions
INSERT INTO agc_function (id, code, name, description, category, sort_index, create_time, update_time)
VALUES
    ('APP_READ', 'APP_READ', 'Read Application', 'Permission to read applications', 'Application', 1, CURRENT_TIMESTAMP, NULL),
    ('APP_ADD', 'APP_ADD', 'Add Application', 'Permission to add new applications', 'Application', 2, CURRENT_TIMESTAMP, NULL),
    ('APP_EDIT', 'APP_EDIT', 'Edit Application', 'Permission to edit applications', 'Application', 3, CURRENT_TIMESTAMP, NULL),
    ('APP_DELETE', 'APP_DELETE', 'Delete Application', 'Permission to delete applications', 'Application', 4, CURRENT_TIMESTAMP, NULL),
    ('APP_AUTH', 'APP_AUTH', 'Authorize Application', 'Permission to authorize applications', 'Application', 5, CURRENT_TIMESTAMP, NULL),
    ('CONFIG_READ', 'CONFIG_READ', 'Read Configuration', 'Permission to read configurations', 'Configuration', 6, CURRENT_TIMESTAMP, NULL),
    ('CONFIG_ADD', 'CONFIG_ADD', 'Add Configuration', 'Permission to add configurations', 'Configuration', 7, CURRENT_TIMESTAMP, NULL),
    ('CONFIG_EDIT', 'CONFIG_EDIT', 'Edit Configuration', 'Permission to edit configurations', 'Configuration', 8, CURRENT_TIMESTAMP, NULL),
    ('CONFIG_DELETE', 'CONFIG_DELETE', 'Delete Configuration', 'Permission to delete configurations', 'Configuration', 9, CURRENT_TIMESTAMP, NULL),
    ('CONFIG_PUBLISH', 'CONFIG_PUBLISH', 'Publish Configuration', 'Permission to publish configurations', 'Configuration', 10, CURRENT_TIMESTAMP, NULL),
    ('CONFIG_OFFLINE', 'CONFIG_OFFLINE', 'Offline Configuration', 'Permission to offline configurations', 'Configuration', 11, CURRENT_TIMESTAMP, NULL),
    ('NODE_READ', 'NODE_READ', 'Read Node', 'Permission to read nodes', 'Node', 12, CURRENT_TIMESTAMP, NULL),
    ('NODE_ADD', 'NODE_ADD', 'Add Node', 'Permission to add nodes', 'Node', 13, CURRENT_TIMESTAMP, NULL),
    ('NODE_DELETE', 'NODE_DELETE', 'Delete Node', 'Permission to delete nodes', 'Node', 14, CURRENT_TIMESTAMP, NULL),
    ('CLIENT_REFRESH', 'CLIENT_REFRESH', 'Refresh Client', 'Permission to refresh clients', 'Client', 15, CURRENT_TIMESTAMP, NULL),
    ('CLIENT_DISCONNECT', 'CLIENT_DISCONNECT', 'Disconnect Client', 'Permission to disconnect clients', 'Client', 16, CURRENT_TIMESTAMP, NULL),
    ('CLIENT_READ', 'CLIENT_READ', 'Read Client', 'Permission to read clients', 'Client', 16, CURRENT_TIMESTAMP, NULL),
    ('USER_READ', 'USER_READ', 'Read User', 'Permission to read users', 'User', 17, CURRENT_TIMESTAMP, NULL),
    ('USER_ADD', 'USER_ADD', 'Add User', 'Permission to add users', 'User', 18, CURRENT_TIMESTAMP, NULL),
    ('USER_EDIT', 'USER_EDIT', 'Edit User', 'Permission to edit users', 'User', 19, CURRENT_TIMESTAMP, NULL),
    ('USER_DELETE', 'USER_DELETE', 'Delete User', 'Permission to delete users', 'User', 20, CURRENT_TIMESTAMP, NULL),
    ('ROLE_READ', 'ROLE_READ', 'Read Role', 'Permission to read roles', 'Role', 21, CURRENT_TIMESTAMP, NULL),
    ('ROLE_ADD', 'ROLE_ADD', 'Add Role', 'Permission to add roles', 'Role', 22, CURRENT_TIMESTAMP, NULL),
    ('ROLE_EDIT', 'ROLE_EDIT', 'Edit Role', 'Permission to edit roles', 'Role', 23, CURRENT_TIMESTAMP, NULL),
    ('ROLE_DELETE', 'ROLE_DELETE', 'Delete Role', 'Permission to delete roles', 'Role', 24, CURRENT_TIMESTAMP, NULL),
    ('SERVICE_READ', 'SERVICE_READ', 'Read Service', 'Permission to read services', 'Service', 25, CURRENT_TIMESTAMP, NULL),
    ('SERVICE_ADD', 'SERVICE_ADD', 'Add Service', 'Permission to add services', 'Service', 26, CURRENT_TIMESTAMP, NULL),
    ('SERVICE_DELETE', 'SERVICE_DELETE', 'Delete Service', 'Permission to delete services', 'Service', 27, CURRENT_TIMESTAMP, NULL),
    ('LOG_READ', 'LOG_READ', 'Read Log', 'Permission to read system logs', 'Log', 28, CURRENT_TIMESTAMP, NULL)
ON CONFLICT (id) DO UPDATE
SET code = EXCLUDED.code,
    name = EXCLUDED.name,
    description = EXCLUDED.description,
    category = EXCLUDED.category,
    sort_index = EXCLUDED.sort_index,
    update_time = CURRENT_TIMESTAMP;

-- Super Administrator and Administrator get all permission functions.
INSERT INTO agc_role_function (id, role_id, function_id, create_time)
SELECT
    md5(r.id || ':' || f.id),
    r.id,
    f.id,
    CURRENT_TIMESTAMP
FROM agc_role r
CROSS JOIN agc_function f
WHERE r.id IN (
    '00000000-0000-0000-0000-000000000001',
    '00000000-0000-0000-0000-000000000002'
)
  AND NOT EXISTS (
      SELECT 1
      FROM agc_role_function existing
      WHERE existing.role_id = r.id
        AND existing.function_id = f.id
  );

-- Operator gets application and configuration permissions.
INSERT INTO agc_role_function (id, role_id, function_id, create_time)
SELECT
    md5(r.id || ':' || f.id),
    r.id,
    f.id,
    CURRENT_TIMESTAMP
FROM agc_role r
JOIN agc_function f
  ON f.code IN (
      'APP_READ',
      'APP_ADD',
      'APP_EDIT',
      'APP_DELETE',
      'APP_AUTH',
      'CONFIG_READ',
      'CONFIG_ADD',
      'CONFIG_EDIT',
      'CONFIG_DELETE',
      'CONFIG_PUBLISH',
      'CONFIG_OFFLINE'
  )
WHERE r.id = '00000000-0000-0000-0000-000000000003'
  AND NOT EXISTS (
      SELECT 1
      FROM agc_role_function existing
      WHERE existing.role_id = r.id
        AND existing.function_id = f.id
  );

-- Verification queries
SELECT id, name, is_system FROM agc_role ORDER BY id;
SELECT count(*) AS function_count FROM agc_function;
SELECT role_id, count(*) AS permission_count
FROM agc_role_function
GROUP BY role_id
ORDER BY role_id;
