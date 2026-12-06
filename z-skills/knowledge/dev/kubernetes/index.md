# Kubernetes 知识库

## 介绍

本知识库面向 Kubernetes 容器编排平台，覆盖 Deployment / Service / Ingress / ConfigMap / Secret / HPA / VPA / NetworkPolicy / 安全策略 / 多集群（Karmada）/ 备份恢复（Velero）/ Kustomize 多环境配置。
适用：使用 K8s 部署服务的项目。
不适用：纯 Docker 容器化（见 `../docker/`）、CI/CD 流水线（见 `../gitlab-ci/`）。

## 文件清单（本知识库实际产出的文件）

| 文件 | 内容 | 强 trigger |
|---|---|---|
| `index.md` | 路由 + 文件清单 + 消费契约 | 入口 必读 |
| `red-lines.md` | K8s 编码红线（资源限制 / 健康检查） | spec + execute + review 必读 |
| `operations.md` | Deployment / Service / Ingress 等核心 YAML 模板 | execute 必读 |
| `review.md` | K8s review 检查清单 | review 必读 |
| `debug.md` | Pod 排查决策表 + kubectl 命令 | debug 必读 |
| `basics.md` | 项目结构 / 工具链 / 常用命令速查 | 全阶段 按需 |
| `autoscaling.md` | HPA / VPA 深度配置（特殊主题） | 涉及伸缩时 必读 |
| `backup.md` | Velero 备份恢复（特殊主题） | 涉及备份恢复时 必读 |
| `multicluster.md` | 多集群（Karmada / kubectl context）（特殊主题） | 涉及多集群时 必读 |

## 章节索引（按执行场景路由）

| 执行场景 | 必读文件 | 按需文件 |
|---|---|---|
| z-spec 决策 | red-lines.md + basics.md | autoscaling.md / backup.md / multicluster.md |
| z-execute 涉及伸缩 | operations.md + autoscaling.md | red-lines.md |
| z-execute 涉及备份 | backup.md | / |
| z-execute 涉及多集群 | multicluster.md | operations.md |
| dev-review 审查 | review.md + red-lines.md | / |
| z-debug bug | debug.md + red-lines.md | operations.md |
| z-explore 分析 | basics.md + review.md | / |

## 消费契约（流程 skill 必读 — 强制门禁）

下列为本栈必读范围；同一上下文按[必读资料复用](../../../conventions/habits.md#必读资料复用)补齐，不因再次进入技能而从头重读。

1. 读 `./index.md`（本文件）
2. 按"章节索引"加载必读文件（绝对路径 Read）
3. spec.md 状态追踪段记录"已读 knowledge"清单
4. pre-commit hook 校验记录完整性（lint L12，阶段 5.3 接入）

子代理派遣时：
- 父 skill 只传 task facts、产物路径与 `knowledge_scope_hint`；子代理自读本 index、`red-lines.md` 与相关 review/operations 文件
- 跨技术栈方法学（rollback drill / blast radius / Critical 上报）参考 `../sre/`

## LLM 判断是否需要读取

- 项目 CLAUDE.md `## 技术栈` 段声明 `kubernetes` / `k8s` → **必读**
- 任务涉及 `k8s/` / `manifests/` / `Chart.yaml` / `values*.yaml` / `kubectl` / `helm` → **必读**
- 任务涉及 `kind: Deployment / Service / Ingress / HPA / Secret / ConfigMap / NetworkPolicy / PodDisruptionBudget` → **必读**
- 仅涉及 Dockerfile（不部署到 K8s）→ **不读**

## 跨技术栈通用资源（参考）

- `../common/` — 跨 dev 通用知识
- `../sre/` — SRE 流程方法学与监控检查
- `../docker/` — K8s 消费的镜像构建知识
- `../gitlab-ci/` — K8s GitOps 部署流水线

## 推迟到其他知识库的内容（manager 跟踪）

- 流程红线 #5/#6/#7/#9/#10/#11、共性前置步骤、反方视角、Lite 模式、Critical 上报、危险信号、自我合理化、发布流程、故障处理流程、回滚策略、DB 迁移 → 已抽到 `../sre/`
