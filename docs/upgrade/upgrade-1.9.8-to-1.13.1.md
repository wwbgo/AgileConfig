# AgileConfig 1.9.8 升级到 1.13.1 帮助文档

## 结论

从 `1.9.8` 升级到当前 `1.13.1` 时，数据库结构主要有三类变化：

| 表 | 变化 | 历史数据策略 |
| --- | --- | --- |
| `agc_app` | 新增 `creator` 字段，替代旧字段 `app_admin` | 保留 `app_admin`，把旧值复制到 `creator` |
| `agc_user_role` | 旧整数角色 `role` 改为字符串角色 `role_id` | 先复制映射，再删除旧的 `role` 字段，不删除用户角色记录 |
| 无 | 新增 RBAC 表 | 新表，不影响已有业务数据 |

新增表：

- `agc_role`
- `agc_function`
- `agc_role_function`

旧角色映射关系：

| 旧 `role` | 含义 | 新 `role_id` |
| --- | --- | --- |
| `0` | SuperAdmin | `00000000-0000-0000-0000-000000000001` |
| `1` | Admin | `00000000-0000-0000-0000-000000000002` |
| `2` | NormalUser / Operator | `00000000-0000-0000-0000-000000000003` |

## 为什么会出现“字段不存在”

当前版本的建表逻辑在 `EnsureTables.Ensure` 中，只有在检测不到 `agc_app` 表时才会批量创建或同步所有表。已经存在 `agc_app` 的老库不会自动补齐以下内容：

- `agc_app.creator`
- `agc_user_role.role_id`
- `agc_role`
- `agc_function`
- `agc_role_function`

所以直接替换程序后，运行到角色权限相关代码时就会报数据库字段或表不存在。

## 升级文件

按实际数据库类型选择对应脚本：

| 数据库 | 脚本 |
| --- | --- |
| MySQL | [mysql_upgrade_1.9.8_to_1.13.1.sql](sql/mysql_upgrade_1.9.8_to_1.13.1.sql) |
| SQL Server | [sqlserver_upgrade_1.9.8_to_1.13.1.sql](sql/sqlserver_upgrade_1.9.8_to_1.13.1.sql) |
| PostgreSQL | [postgresql_upgrade_1.9.8_to_1.13.1.sql](sql/postgresql_upgrade_1.9.8_to_1.13.1.sql) |
| SQLite | [sqlite_upgrade_1.9.8_to_1.13.1.sql](sql/sqlite_upgrade_1.9.8_to_1.13.1.sql) |
| Oracle | [oracle_upgrade_1.9.8_to_1.13.1.sql](sql/oracle_upgrade_1.9.8_to_1.13.1.sql) |

PostgreSQL 同实例克隆备份和回滚脚本：

| 用途 | 脚本 |
| --- | --- |
| 克隆备份 | [postgresql_backup_clone.sql](sql/postgresql_backup_clone.sql) |
| 克隆回滚 | [postgresql_rollback_from_clone.sql](sql/postgresql_rollback_from_clone.sql) |

PostgreSQL RBAC 种子数据脚本：

| 用途 | 脚本 |
| --- | --- |
| 补齐系统角色、权限函数、角色权限绑定 | [postgresql_rbac_seed.sql](sql/postgresql_rbac_seed.sql) |

`postgresql_upgrade_1.9.8_to_1.13.1.sql` 已自动引用该种子脚本。已经执行过旧版升级脚本的 PostgreSQL 库，可以单独执行 `postgresql_rbac_seed.sql`。

脚本按目标数据库只执行一次，不要重复执行。`SQL Server` 和 `PostgreSQL` 脚本对新增字段做了存在性判断，但正式升级仍应按“先备份、再执行、后验证”的流程操作。

## 升级步骤

### 1. 确认数据库类型

查看服务配置中的 `db:provider`：

- `mysql`
- `sqlserver`
- `npgsql` 或 `postgresql`
- `sqlite`
- `oracle`

### 2. 停服

停止所有 AgileConfig 节点，尤其是集群模式下不要只停一个节点。

### 3. 备份数据库

完整备份目标数据库或 SQLite 数据库文件。不要跳过这一步。虽然脚本不会删除业务数据，但生产升级必须可回滚。

### 4. 执行 SQL

MySQL：

```bash
mysql -u <user> -p <database> < docs/upgrade/sql/mysql_upgrade_1.9.8_to_1.13.1.sql
```

SQL Server：

```bash
sqlcmd -S <server> -U <user> -P <password> -d <database> -i docs/upgrade/sql/sqlserver_upgrade_1.9.8_to_1.13.1.sql
```

PostgreSQL：

```bash
psql -h <host> -U <user> -d <database> -f docs/upgrade/sql/postgresql_upgrade_1.9.8_to_1.13.1.sql
```

如果已经执行过升级脚本，但 `agc_role`、`agc_function` 或 `agc_role_function` 仍为空，单独补齐 RBAC 种子数据：

```bash
psql -h <host> -U <user> -d <database> \
  -f docs/upgrade/sql/postgresql_rbac_seed.sql
```

SQLite：

先备份 `.db` 文件，再使用数据库工具对目标文件执行：

```text
docs/upgrade/sql/sqlite_upgrade_1.9.8_to_1.13.1.sql
```

Oracle：

```bash
sqlplus <user>/<password>@<service> @docs/upgrade/sql/oracle_upgrade_1.9.8_to_1.13.1.sql
```

PostgreSQL 同实例克隆备份：

```bash
psql -h <host> -p 5432 -U postgres -d postgres \
  -f docs/upgrade/sql/postgresql_backup_clone.sql
```

该脚本会把 `agileconfig` 克隆为 `agileconfig_bak`。如果已有同名备份库，会被覆盖，请先确认。

PostgreSQL 同实例克隆回滚：

```bash
psql -h <host> -p 5432 -U postgres -d postgres \
  -f docs/upgrade/sql/postgresql_rollback_from_clone.sql
```

回滚脚本会：

1. 把当前 `agileconfig` 重命名为 `agileconfig_failed`。
2. 把 `agileconfig_bak` 重命名为 `agileconfig`。
3. 保留 `agileconfig_failed` 用于排查。

### 5. 执行后验证

执行脚本后、启动程序前，检查：

```sql
-- 旧角色应该已全部映射，预期为 0
SELECT COUNT(*) FROM agc_user_role WHERE role_id IS NULL;

-- 应用创建人应该已从 app_admin 复制过来
SELECT id, app_admin, creator FROM agc_app;
```

确认 `agc_role`、`agc_function`、`agc_role_function` 三张表已经存在。

### 6. 部署并启动 1.13.1

当前版本目标框架是 `net10.0`，服务器需要安装对应的 ASP.NET Core Runtime 10 或使用新版 Docker 镜像。

PostgreSQL 升级脚本已包含 RBAC 种子数据；如果已单独执行过 `postgresql_rbac_seed.sql`，可以不再依赖管理节点首次启动补齐。启动逻辑本身也是幂等的，会继续检查并修正缺失项。

建议先启动一个 `adminConsole=true` 的管理节点。启动时系统会检查并补齐内置权限函数、系统角色和角色权限绑定：

- 首次启动会向 `agc_function` 写入内置权限点。
- 会创建 `Super Administrator`、`Administrator`、`Operator` 三个系统角色。
- 会补齐系统角色的权限绑定。

如果所有节点都配置为 `adminConsole=false`，管理端初始化逻辑不会自动运行。需要至少临时启动一个管理节点完成 RBAC 初始化，或确认后续不会使用管理端。

### 7. 启动后验证

- 查看日志，确认不再出现 `no such column`、`Invalid column name` 或 `Unknown column`。
- 使用旧管理员账号登录管理端。
- 检查用户列表中的角色是否正常显示。
- 检查应用列表中的创建人或管理员信息是否仍存在。
- 检查配置发布、客户端连接、历史发布记录是否正常。
- 检查 `agc_function` 中是否有内置权限数据：

```sql
SELECT COUNT(*) FROM agc_function;
```

预期大于 `0`。

## 历史数据说明

脚本不会清空或重建现有业务表，只会：

1. 给 `agc_app` 增加 `creator`。
2. 将 `agc_app.app_admin` 的值复制到 `agc_app.creator`。
3. 给 `agc_user_role` 增加 `role_id`。
4. 按旧枚举值把 `role` 转换为新的角色 ID。
5. 创建三张新 RBAC 表。
6. 删除已经完成映射的旧 `agc_user_role.role` 字段。

`agc_app.app_admin` 在 SQL 脚本中被保留，便于审计和回滚排查。

## 回滚

升级失败或需要回退时：

1. 停止 1.13.1 服务。
2. 恢复升级前备份的数据库。
3. 部署回 1.9.8 版本程序。

PostgreSQL 如果使用的是同实例克隆方式，可执行：

```bash
psql -h <host> -p 5432 -U postgres -d postgres \
  -f docs/upgrade/sql/postgresql_rollback_from_clone.sql
```

该脚本会保留失败的 `agileconfig_failed`，并将备份库重新切换为 `agileconfig`。

不要在新版本已经写入数据后再直接用旧数据库覆盖，否则会丢失升级后产生的新数据。

## MongoDB 说明

MongoDB 没有关系型字段缺失问题，但旧文档同样建议补一次字段，保持和 1.13.1 模型一致：

```javascript
db.App.updateMany(
  { AppAdmin: { $exists: true } },
  [{ $set: { Creator: "$AppAdmin" } }]
);

db.UserRole.updateMany(
  { Role: 0 },
  { $set: { RoleId: "00000000-0000-0000-0000-000000000001" } }
);

db.UserRole.updateMany(
  { Role: 1 },
  { $set: { RoleId: "00000000-0000-0000-0000-000000000002" } }
);

db.UserRole.updateMany(
  { Role: 2 },
  { $set: { RoleId: "00000000-0000-0000-0000-000000000003" } }
);
```

MongoDB 集合名使用实体类名，例如 `App`、`UserRole`、`Role`、`Function`、`RoleFunction`。
