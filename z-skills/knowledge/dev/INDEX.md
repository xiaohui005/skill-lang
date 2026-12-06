# 技术栈知识库总索引（`knowledge/dev/`）

各工作流技能按目标仓库特征与**本次任务实际触及面**匹配下表目录（`z-init` 全仓体检按仓库依赖全量匹配 `red-lines.md`；`z-spec` / `z-execute` / `z-debug` / `z-explore` **只加载本次任务实际涉及的技术栈**，避免无关跨栈空读）：

- **标准结构栈直达规则（省去多余中转轮次）**：对 `spring-cloud`、`postgres`、`mysql`、`redis`、`vue3-web` 五个标准目录，可直接按当前阶段直读对应文件：
  - `z-init`：`red-lines.md`
  - `z-spec`：`red-lines.md` + `basics.md`
  - `z-execute`（编码）：`red-lines.md` + `operations.md`
  - `z-execute`（`§ 收口审查`）/ `z-explore`：`review.md` + `red-lines.md`
  - `z-debug`：`debug.md`（若无则 `operations.md`）+ `red-lines.md`
- **含专项子文件的复合栈**：对 `go-zero`、`ant-design-pro`、`react-web`、`flutter`、`sre`、`docker`、`kubernetes`、`gitlab-ci`、`common`，先读其 `index.md` 再按需加载专项子文件。

| 目录名（`{tech}`） | 触发条件（仓库特征 + 任务触及面） | 核心覆盖范围 |
|---|---|---|
| `spring-cloud` | `pom.xml` / `build.gradle` 含 Spring Boot / Spring Cloud / MyBatis-Plus / JPA / Feign / Dubbo 且任务涉及后端代码 | Java 17/21+ 微服务分层、事务与 AOP 陷阱、`BigDecimal` 精度、MQ Outbox/Inbox、有状态内存引擎隔离 |
| `go-zero` | `go.mod` 含 `github.com/zeromicro/go-zero` 或存在 `.api` / `goctl` 且任务涉及后端代码 | Go-Zero API/RPC/Model/asynq 规范、错误处理、并发与韧性 |
| `postgres` | PostgreSQL / TimescaleDB 项目中涉及表结构/迁移脚本、新增或修改 SQL/索引、并发条件更新/锁定读或慢查询（仅调用既有简单 CRUD Mapper 且不改 SQL/表结构时免读） | PG 14–18+ 建模、`CONCURRENTLY` 非事务并发索引、锁超时、Partial Unique Index、单向版本迁移 |
| `mysql` | MySQL / TiDB 项目中涉及表结构/DDL、新增或修改 SQL/索引、并发条件更新/锁定读或慢查询（仅调用既有简单 CRUD 且不改 SQL 时免读） | MySQL 5.7/8.0 / TiDB 字段、索引、Online DDL 与兼容矩阵 |
| `redis` | 任务涉及缓存读写、Key/TTL 设计、缓存一致性或评估分布式锁（不涉及缓存与锁的任务免读） | Key 命名、TTL、分布式锁准入与续期、缓存穿透/击穿/雪崩、一致性 |
| `vue3-web` | `package.json` 含 `vue` (`^3.x`) 且任务涉及前端页面/状态/接口联调 | Vue 3 C 端（FSD + 实时流 + `decimal.js` + 单飞 401 防重放）与中后台 Monorepo 规范 |
| `react-web` | `package.json` 含 `react` + Next.js / Vite 且任务涉及前端代码 | React / Next.js 组件边界、数据获取、渲染策略与性能 |
| `ant-design-pro` | `package.json` 含 `@ant-design/pro-*` 或 `@umijs/max` 且任务涉及中后台前端 | React 中后台 ProTable / ProForm / OpenAPI 与权限规范 |
| `flutter` | `pubspec.yaml` 含 `flutter` 且任务涉及移动端代码 | Flutter / Dart 分层、Riverpod 状态管理、路由与多端适配 |
| `docker` | 任务涉及 `Dockerfile` / `docker-compose` / 镜像构建层优化 | 多阶段构建、非 root 安全、层缓存与容器排障 |
| `kubernetes` | 任务涉及 K8s Manifest / Helm / Kustomize / ArgoCD 工作负载 | 资源配额、探针、滚动策略、PDB、HPA 与多集群配置 |
| `gitlab-ci` | 任务编写或排查 `.gitlab-ci.yml` / Runner | Stage 屏障、Cache/Artifacts、Rules 条件与安全变量 |
| `sre` | 任务涉及**破坏性/跨期数据库迁移**（删改列、类型变更、双写回填 EMC）、生产发布编排或线上应急（常规新增可空列/新表/建索引仅读对应数据库知识库，免读 `sre`） | `db-migration.md`（破坏性跨期 EMC）、发布核查、告警与故障响应 |
| `common` | 跨语言架构重构、领域建模（DDD）或复杂异步模式选型 | 通用架构原则、DDD 边界、跨栈异步队列/流选型 |
