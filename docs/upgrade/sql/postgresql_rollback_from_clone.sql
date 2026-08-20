-- PostgreSQL same-instance clone rollback
-- Version: AgileConfig 1.9.8 -> 1.13.1
--
-- This script rolls back by renaming databases:
--   agileconfig       -> agileconfig_failed
--   agileconfig_bak   -> agileconfig
--
-- The failed/upgraded database is kept as agileconfig_failed for diagnosis.
-- The previous agileconfig_bak name disappears after this script because it
-- becomes the active agileconfig database.
--
-- Run this script while connected to the "postgres" maintenance database:
--
--   psql -h <host> -p 5432 -U postgres -d postgres \
--     -f docs/upgrade/sql/postgresql_rollback_from_clone.sql
--
-- Requirements:
--   1. Stop all AgileConfig nodes.
--   2. Verify that agileconfig_bak is the pre-upgrade snapshot.
--   3. Use a superuser or a role with ALTER DATABASE, DROP DATABASE,
--      and pg_signal_backend privileges.

\set ON_ERROR_STOP on

-- Always run database-level operations from the maintenance database.
\connect postgres

-- Terminate connections to all databases involved in the rollback.
-- This includes any previous agileconfig_failed database.
SELECT pg_terminate_backend(pid)
FROM pg_stat_activity
WHERE datname IN ('agileconfig', 'agileconfig_bak', 'agileconfig_failed')
  AND pid <> pg_backend_pid();

-- Wait briefly for terminated backends to disappear.
SELECT pg_sleep(1);

-- Check that none of the involved databases still have active connections.
-- The expected value is 0.
SELECT count(*) AS rollback_connections
FROM pg_stat_activity
WHERE datname IN ('agileconfig', 'agileconfig_bak', 'agileconfig_failed');

-- Remove a failed database left by a previous rollback attempt.
DROP DATABASE IF EXISTS agileconfig_failed;

-- Preserve the current upgraded/failed database under a diagnostic name.
ALTER DATABASE agileconfig RENAME TO agileconfig_failed;

-- Promote the pre-upgrade backup back to the active database name.
ALTER DATABASE agileconfig_bak RENAME TO agileconfig;

-- Verify the final database names.
SELECT datname
FROM pg_database
WHERE datname IN ('agileconfig', 'agileconfig_failed')
ORDER BY datname;
