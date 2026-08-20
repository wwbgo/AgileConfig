-- AgileConfig database upgrade: 1.9.8 -> 1.13.1
-- Database: SQL Server
--
-- Important:
-- 1. Back up the target database before running this script.
-- 2. Stop all AgileConfig server nodes.
-- 3. Run this script once.
-- 4. Start the new version. The admin console will seed built-in RBAC
--    functions/roles on startup after the missing tables exist.

-- Preserve the old application administrator id as the new creator id.
-- The old app_admin column is intentionally kept for rollback and audit.
IF COL_LENGTH(N'dbo.agc_app', N'creator') IS NULL
BEGIN
    ALTER TABLE dbo.agc_app ADD creator NVARCHAR(36) NULL;
END;
GO

UPDATE dbo.agc_app
SET creator = app_admin
WHERE app_admin IS NOT NULL
  AND app_admin <> '';
GO

-- Migrate agc_user_role from the old integer Role enum to string role_id.
-- 0 = SuperAdmin, 1 = Admin, 2 = NormalUser/Operator.
IF COL_LENGTH(N'dbo.agc_user_role', N'role_id') IS NULL
BEGIN
    ALTER TABLE dbo.agc_user_role ADD role_id NVARCHAR(64) NULL;
END;
GO

UPDATE dbo.agc_user_role
SET role_id = CASE [role]
    WHEN 0 THEN '00000000-0000-0000-0000-000000000001'
    WHEN 1 THEN '00000000-0000-0000-0000-000000000002'
    WHEN 2 THEN '00000000-0000-0000-0000-000000000003'
    ELSE NULL
END;
GO

-- Verify no unmapped legacy roles remain before dropping the old column.
-- The expected count is 0.
-- SELECT COUNT(*) FROM dbo.agc_user_role WHERE role_id IS NULL;
-- GO

IF COL_LENGTH(N'dbo.agc_user_role', N'role') IS NOT NULL
BEGIN
    ALTER TABLE dbo.agc_user_role DROP COLUMN [role];
END;
GO

-- New RBAC tables used by 1.11.1 and later.
IF OBJECT_ID(N'dbo.agc_role', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.agc_role (
        [name] NVARCHAR(128) NULL,
        [description] NVARCHAR(512) NULL,
        [is_system] BIT NOT NULL,
        [create_time] DATETIME NOT NULL,
        [update_time] DATETIME NULL,
        [id] NVARCHAR(64) NOT NULL,
        CONSTRAINT [PK_agc_role] PRIMARY KEY CLUSTERED ([id] ASC)
    );
END;
GO

IF OBJECT_ID(N'dbo.agc_function', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.agc_function (
        [code] NVARCHAR(64) NULL,
        [name] NVARCHAR(128) NULL,
        [description] NVARCHAR(512) NULL,
        [category] NVARCHAR(64) NULL,
        [sort_index] INT NOT NULL,
        [create_time] DATETIME NOT NULL,
        [update_time] DATETIME NULL,
        [id] NVARCHAR(64) NOT NULL,
        CONSTRAINT [PK_agc_function] PRIMARY KEY CLUSTERED ([id] ASC)
    );
END;
GO

IF OBJECT_ID(N'dbo.agc_role_function', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.agc_role_function (
        [role_id] NVARCHAR(64) NULL,
        [function_id] NVARCHAR(64) NULL,
        [create_time] DATETIME NOT NULL,
        [id] NVARCHAR(36) NOT NULL,
        CONSTRAINT [PK_agc_role_function] PRIMARY KEY CLUSTERED ([id] ASC)
    );
END;
GO
