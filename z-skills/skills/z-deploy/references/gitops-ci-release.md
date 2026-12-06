# Spring Cloud 与前后端分离项目通用发布模式参考

本文件梳理常见微服务与前后端分离架构的 CI/CD 发布链路、迁移屏障与盯盘要点。当目标仓库存在专属发布手册（如 `.agents/release-runbook.md` 或 `ci/README.md`）时，以项目手册与真实 CI 配置文件为准。

---

## 一、两类主流触发模型对比

| 维度 | 模式 A：环境分支驱动（GitFlow / Trunk + Env Branch） | 模式 B：不可变版本 Tag 驱动 |
|---|---|---|
| **典型触发条件** | 合入或推送 `test` / `staging` / `pre` / `prod` 分支自动触发流水线 | 推送匹配正则的 Tag（如 `v1.4.2`）触发生产/预发流水线 |
| **常见搭配** | GitLab CI + 镜像仓库 + GitOps 仓库（Kustomize/Helm + ArgoCD） + Pages/CDN | GitLab CI / GitHub Actions + 镜像 Tag + Helm / K8s / Swarm 滚动 |
| **发布前必查** | `git fetch origin` 后核对源分支与目标环境分支之间的提交差集，防止顺带发出他人未验收改动 | 同时核对最近创建的 Tag、主干最新 Tag 与线上实际运行的镜像版本是否一致 |

---

## 二、后端微服务流水线典型阶段屏障

在包含数据库迁移与多模块构建的 Spring Cloud 项目中，流水线通常按以下顺序串行把关：

1. **静态与隔离验证（`validate`）**：
   - 校验 SQL 迁移脚本命名、版本号连续性、危险 DDL 拦截规则，并在临时容器库中验证从基线到最新版本的全链可执行性。
2. **受控数据库迁移（`database / migrate`）**：
   - 先于应用镜像部署执行增量迁移（Flyway / Liquibase / 自研迁移脚本），写入 schema history。
   - **安全铁律**：涉及表结构变更时，新 SQL 必须与当前线上旧版 Pod 兼容（Expand 阶段只增不删改旧列），否则迁移完成到新 Pod 滚更完毕之间的窗口期会导致线上旧 Pod 报错。
3. **配置与密钥同步（`config / env`）**：
   - Nacos 配置中心变更或 K8s Secret / SealedSecret 同步需在应用新实例拉起前生效。
4. **多模块构建与镜像推送（`build`）**：
   - Maven / Gradle Reactor 编译打包变更服务或全量服务镜像，推送至容器镜像仓库并记录不可变镜像摘要（`@sha256:...`）。
5. **部署触发与收敛（`deploy / gitops`）**：
   - **直接部署型**：CI 直接调用 `kubectl rollout status` / `helm upgrade --wait`。
   - **GitOps 拉取型**：CI 向独立 GitOps 仓库提交新镜像摘要，由 ArgoCD / Flux 异步拉取并滚动更新 K8s Deployment/StatefulSet——**注意此时主仓库 CI 变绿不代表新 Pod 已上线，必须验证运行面已收敛**。

---

## 三、跨服务与前后端发布顺序原则

| 变更性质 | 安全发布顺序 |
|---|---|
| **新增接口 / 响应新增可选字段** | 先发布提供方（`*-server` 后端）并确认就绪 → 再发布调用方（下游微服务或前端 Web/App） |
| **废弃接口或删除字段** | 第 1 次发布移除所有调用方对该字段/接口的依赖 → 观察无流量后 → 第 2 次发布再清理提供方代码与数据库列 |
| **MQ 消息载荷扩展** | 先升级消费者兼容新旧载荷 → 再升级生产者发送新字段 |

---

## 四、流水线盯盘与故障处置清单

1. **精准定位本次流水线**：通过 GitLab MCP（`list_pipelines` 传入 `ref` 与 `sha`、`list_pipeline_jobs`、`wait_for_pipeline`）或 `glab ci status` / `gh run watch` 绑定当前提交 SHA，避免误看并发的其他流水线。
2. **失败分级处置**：
   - **编译 / 代码检查 / 隔离验证失败**：拉取 `get_pipeline_job_output` 日志修复代码或未入共享库的脚本后重新推送。
   - **共享库迁移阶段失败**：事务型迁移回滚后排查根因；**非事务型迁移（如 PostgreSQL `CREATE INDEX CONCURRENTLY`）失败严禁盲目点击 Retry**，需先确认库内是否残留 `INVALID` 索引或半成品状态。
   - **镜像已构建但运行面未生效**：检查 GitOps 同步状态、K8s Pod 事件（`ImagePullBackOff` / `CrashLoopBackOff` / Readiness 探针未过）及 Nacos 配置是否漏推。
