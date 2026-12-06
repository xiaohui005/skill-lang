# 数据库迁移铁律

1. 本服务使用 PostgreSQL + Flyway 管理表结构迁移，迁移目录为 `src/main/resources/db/migration/`。
2. **严禁修改任何已合入的 `V1__*.sql` 等历史迁移文件**（会导致 Flyway checksum 校验失败阻断发布）。
3. 所有新增字段、索引或新表必须新增递增版本脚本 `V{N}__{description}.sql`，遵循 Expand-Migrate-Contract 先兼容扩展原则。
4. 时间字段统一使用 `TIMESTAMPTZ`，金额字段统一使用 `NUMERIC(18, 2)`。
