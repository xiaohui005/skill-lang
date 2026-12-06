# Docker 知识库

## 介绍

本知识库面向 Docker 容器化技术栈，覆盖 Dockerfile 编写、多阶段构建、镜像优化、Docker Compose 开发栈、容器诊断与排查。
适用：使用 Docker 作为构建/运行容器的项目（Go / 前端 / Next.js / 通用应用）。
不适用：纯 Kubernetes 编排（见 `../kubernetes/`）、CI/CD 流水线（见 `../gitlab-ci/`）。

## 文件清单（本知识库实际产出的文件）

| 文件 | 内容 | 强 trigger |
|---|---|---|
| `index.md` | 路由 + 文件清单 + 消费契约 | 流程 skill 入口 必读 |
| `red-lines.md` | Docker 编码红线（latest 禁 / root 禁）| spec + execute + review 必读 |
| `operations.md` | Dockerfile 模板 / Compose / BuildKit 操作 | execute 编码 必读 |
| `review.md` | Docker review 检查清单 | review 必读 |
| `debug.md` | 容器诊断决策表 + 命令 | debug 必读 |
| `basics.md` | 基础镜像选择 + 应用类型路由 | spec 全阶段 按需 |

## 章节索引（按执行场景路由）

| 执行场景 | 必读文件 | 按需文件 |
|---|---|---|
| z-spec 决策 | red-lines.md + basics.md | operations.md |
| dev-review 审查 | review.md + red-lines.md | / |
| z-debug bug | debug.md + red-lines.md | operations.md |
| z-explore 分析 | basics.md + review.md | / |

## 消费契约（流程 skill 必读 — 强制门禁）

下列为本栈必读范围；同一上下文按[必读资料复用](../../../conventions/habits.md#必读资料复用)补齐，不因再次进入技能而从头重读。

1. 读 `./index.md`（本文件）
2. 按"章节索引"加载必读文件（绝对路径 Read）
3. spec.md 状态追踪段记录"已读 knowledge"清单（含路径 + 时间戳）
4. pre-commit hook 校验记录完整性（lint L12，阶段 5.3 接入）

子代理派遣时：
- 父 skill 只传 task facts、产物路径与 `knowledge_scope_hint`；子代理自读本 index、`red-lines.md` 与相关 review/operations 文件
- 跨技术栈方法学（rollback drill / blast radius）参考 `../sre/`

## LLM 判断是否需要读取

- 项目 CLAUDE.md `## 技术栈` 段声明 `docker` → **必读**
- 任务涉及 `Dockerfile` / `docker-compose.yml` / `.dockerignore` / `docker build` → **必读**
- 任务涉及容器诊断（`docker logs` / OOMKilled 容器层）→ **必读**
- 任务仅涉及 K8s YAML / Helm chart → **不读**（参考 `../kubernetes/`）

## 跨技术栈通用资源（参考）

- `../common/` — 跨 dev 通用知识
- `../sre/` — SRE 流程方法学（共性前置 / 反方视角四问 / Critical 上报 / blast-radius / rollback-drill）
- `../kubernetes/` — Docker 镜像被 K8s 消费时的部署配置
- `../gitlab-ci/` — Docker 镜像 GitLab CI 构建流水线

## 推迟到其他知识库的内容（manager 跟踪）

- 跨容器栈通用 SRE 方法学（共性前置 / 反方视角 / Lite 模式 / Critical 上报 / 危险信号 / 自我合理化）→ 已抽到 `../sre/`
- 流程红线 #5/#6/#7/#9/#10/#11 → 已抽到 `../sre/red-lines.md`（跨技术栈共性）
