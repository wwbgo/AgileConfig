-- PostgreSQL same-instance clone backup
-- Version: AgileConfig 1.9.8 -> 1.13.1
--
-- Assumptions:
--   source database : agileconfig
--   backup database : agileconfig_bak
--   maintenance DB  : postgres
--
-- Run this script while connected to the "postgres" maintenance database:
--
--   psql -h <host> -p 5432 -U postgres -d postgres \
--     -f docs/upgrade/sql/postgresql_backup_clone.sql
--
-- Requirements:
--   1. Stop all AgileConfig nodes before running this script.
--   2. Use a superuser or a role with CREATEDB, DROP DATABASE,
--      and pg_signal_backend privileges.
--   3. This script overwrites agileconfig_bak if it already exists.
--      Change the backup database name if you need to keep multiple snapshots.

\set ON_ERROR_STOP on

-- Always run database-level operations from the maintenance database.
\connect postgres

-- Terminate connections to the source database.
-- The service should already be stopped; this removes stale psql/GUI sessions.
SELECT pg_terminate_backend(pid)
FROM pg_stat_activity
WHERE datname = 'agileconfig'
  AND pid <> pg_backend_pid();

-- Wait briefly for terminated backends to disappear.
SELECT pg_sleep(1);

-- Check that the source database no longer has active connections.
-- The expected value is 0.
SELECT count(*) AS agileconfig_connections
FROM pg_stat_activity
WHERE datname = 'agileconfig';

-- Clone the source database.
DROP DATABASE IF EXISTS agileconfig_bak;
CREATE DATABASE agileconfig_bak
  WITH TEMPLATE agileconfig;

-- Verify both databases exist.
SELECT datname
FROM pg_database
WHERE datname IN ('agileconfig', 'agileconfig_bak')
ORDER BY datname;
