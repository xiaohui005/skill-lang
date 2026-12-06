# PostgreSQL DDL 与 SQL 审查清单

> 用于收口审查 / PR Review / 变更自检。配合 `./red-lines.md` 与 `./operations.md` 一起使用。

## 1. 版本链与文件规范审查

| 检查项 | 通过条件 |
|---|---|
| 历史不可变 | 已在共享环境执行成功的历史迁移版本文件零修改、零改名、零删除、零重编号 |
| 工具与目录规范 | 遵循目标仓库迁移目录、命名格式及编码规范（UTF-8 无 BOM + LF 换行 + 末尾保留换行） |
| 事务与超时头 | 普通事务脚本不手写 `BEGIN`/`COMMIT`；`CONCURRENTLY` 等事务外操作已按迁移器要求正确脱离事务，且使用 `SET`（非 `SET LOCAL`）；所有 DDL 均设置有限 `lock_timeout` 与 `statement_timeout` |
| 单向 / 双向隔离 | 单向版本文件内无 `DOWN` 回滚段；双向工具严格拆分独立的 `up.sql` 与 `down.sql` |

## 2. 建模、类型与安全边界审查

| 检查项 | 通过条件 |
|---|---|
| 定点精度 | 金额、费率、份额使用 `NUMERIC(p, s)`（或整数最小单位 `BIGINT`），无 `REAL` / `DOUBLE PRECISION` |
| JSON 与时间列 | JSON 列全部使用 `JSONB`（不用 `JSON`）；时间列使用 `TIMESTAMPTZ` 或严格保持与存量基表一致（如既有 `BIGINT` 毫秒时间戳） |
| 软删除唯一性 | 未使用 `(biz_key, deleted)` 联合唯一索引；使用 Partial Unique Index 且 `WHERE` 谓词（`deleted = false` / `deleted = 0` / `deleted_at IS NULL`）与真实列类型一致 |
| 环境隔离与安全 | 显式 Schema 限定（如 `public.tbl`），无硬编码环境库名、跨库三段式引用、`current_database()` 分支；无明文密码/Token；无权限绕过与裸 `TRUNCATE` |
| 元数据与同步 | 表和关键业务字段有清晰 `COMMENT ON`（不含敏感样例）；DDL 与应用层模型/查询语句同步更新 |

## 3. 索引与查询性能审查

| 检查项 | 通过条件 |
|---|---|
| 索引必要性与顺序 | 每个索引均可映射到真实 `WHERE` / `ORDER BY` / `JOIN` / 唯一不变量；组合索引等值在前、范围/排序在后；未机械将低选择性列置首列 |
| 并发构建与约束 | 大表加/删索引采用 `CONCURRENTLY` 并独立成版；大表加约束采用 `NOT VALID` + `VALIDATE CONSTRAINT`；不用 `IF NOT EXISTS` 掩盖索引定义漂移 |
| 查询与 DML 边界 | `UPDATE`/`DELETE` 具备真实有效的顶层 `WHERE`；分页查询有上限；条件列无隐式类型转换或函数包裹列导致的索引失效 |
| 验证证据 | 有本地静态校验/隔离重放结果；涉及存量或复杂查询时有 `EXPLAIN (ANALYZE, BUFFERS)` 或数据副本验证结果 |

## 4. 危险信号表

| 危险信号 | 潜在风险 | 审查处置 |
|---|---|---|
| 大表直接执行非并发 `CREATE INDEX` 或未设 `lock_timeout` 的 `ALTER TABLE` | 持有 `SHARE` / `ACCESS EXCLUSIVE` 锁阻塞全表读写，引发请求排队雪崩 | 🔴 阻断：改用脱离事务的 `CONCURRENTLY` 或补全短 `lock_timeout` |
| `UPDATE` / `DELETE` 缺 `WHERE`、`WHERE TRUE`、`WHERE 1=1`，或仅子查询有 `WHERE` | 误刷全表数据造成灾难性事故 | 🔴 阻断：补充明确外层范围条件、分批策略与影响行数控制 |
| 对软删除表建立 `UNIQUE (biz_key, deleted)` | 同一 `biz_key` 被软删两次后因 `(k, true)` / `(k, 1)` 重复报错 | 🔴 阻断：改用 Partial Unique Index（`WHERE deleted = false` 等） |
| 条件列与参数类型不一致或函数包裹列（如 `WHERE col::date = ...`、数字传给 `varchar`） | 隐式类型转换或表达式运算导致 B-Tree 索引失效，退化为大表 `Seq Scan` | 🔴/🟡 修正参数绑定类型，或改用范围条件 / 表达式索引 |
| 同一非事务脚本中混写 `CREATE INDEX CONCURRENTLY` 与数据 `UPDATE`/`INSERT` | 并发索引失败或超时后，前面 DML 已提交无法原子回滚 | 🔴 阻断：拆分为独立版本文件 |
| 索引 DDL 滥用 `IF NOT EXISTS` | 线上已有同名但列顺序或谓词不同的旧索引时静默跳过，行为与预期不符 | 🟡 去掉 `IF NOT EXISTS` 并核查历史索引定义 |
| 对存量大表直接 `ALTER COLUMN ... TYPE ...` 或 `DROP COLUMN` | 触发全表重写长锁，或导致旧版应用报错且数据不可逆丢失 | 🔴 阻断：改用 Expand-Migrate-Contract 分期迁移 |
| 单向迁移脚本末尾附带 `DOWN` 语句，或修改已执行历史版本 | 部署时刚建的结构被立即删掉，或破坏 checksum 链 | 🔴 阻断：移除 `DOWN` 段、恢复历史文件并新增更高版本前滚 |

## 5. 反方视角四问

1. **版本链安全**：这份 SQL 在空库从初始版本顺序重放能一次通过吗？是否碰了已执行历史文件或依赖特定环境库名？
2. **锁与并发**：在有在线流量的表上执行，最坏锁级别和等锁时间是多少？非事务步骤失败会留下 `INVALID` 索引吗？
3. **不变量与类型**：金额/费率全用定点类型了吗？软删除二次删除或高并发重复请求会被部分唯一索引 / `ON CONFLICT` 接住吗？
4. **回滚可行性**：如果上线后发现应用不兼容或 SQL 逻辑有误，应用能否先回退镜像，数据库能否通过前滚脚本（或受控回滚）止损？不可逆删改有备份/PITR 预案吗？
