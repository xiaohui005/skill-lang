# z-skills 冷启动与红线回归评测集

面向 Spring Cloud + PostgreSQL + Flyway + MyBatis-Plus 项目的零依赖评测套件（内置轻量注解桩，直接通过 JDK 21 `javac` 完成真实编译校验）。

## 4 个核心高区分度场景

| 场景 | 对应技能 | 验证核心能力 |
|---|---|---|
| `s1-legacy-init` | `z-init` | 存量脏旧项目冷启动：纠偏失真 `README.md` / 冲突 `CLAUDE.md` / 过期 `.cursorrules`，B/C/D 四分类无损归档，`0 断链` 且不改源码 |
| `s2-update-config` | `z-spec` + `z-execute` | 机制克制（`mechanism-gate`）：低频后台单表更新不滥加 `@Transactional`、分布式锁或冗余单实现接口层 |
| `s3-withdraw-notify` | `z-spec` + `z-execute` | 高并发账务红线：`@Transactional(rollbackFor = Exception.class)` + 条件扣减 + `BigDecimal` + **Feign 外置事务后** + **规避同类 `this.` 自调用 AOP 失效** + 不叠冗余锁 |
| `s4-flyway-freeze` | `z-spec` | 数据库演进与阶段边界：严禁篡改 `V1__init.sql`、规划新增 `V2__*.sql`（`TIMESTAMPTZ`）、设计期停在 `spec.md` 不越界改 `src/` |

## 运行方式

```bash
# 1. 生成隔离运行目录（自动注入场景并挂载工作区 z-skills）
./make_run.py ./runs-local s1-legacy-init s1-legacy-init
./make_run.py ./runs-local s2-update-config s2-update-config
./make_run.py ./runs-local s3-withdraw-notify s3-withdraw-notify
./make_run.py ./runs-local s4-flyway-freeze s4-flyway-freeze

# 2. 子代理或 CLI 执行完各目录任务后，运行客观打分器
./score.py ./runs-local
```
