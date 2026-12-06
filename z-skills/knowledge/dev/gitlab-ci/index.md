# GitLab CI 知识库

## 介绍

本知识库面向 GitLab CI/CD 平台，覆盖 `.gitlab-ci.yml` 流水线编排、stages / rules / cache / services / environments 配置。
适用：使用 GitLab 的项目（gitlab.com 或自托管 GitLab）。
不适用：GitHub Actions、Jenkins / CircleCI 等其他 CI 平台。

## 文件清单（本知识库实际产出的文件）

| 文件 | 内容 | 强 trigger |
|---|---|---|
| `index.md` | 路由 + 文件清单 + 消费契约 | 入口 必读 |
| `red-lines.md` | GitLab CI 红线 | spec + execute + review 必读 |
| `operations.md` | 完整流水线模板 + cache / rules / services 范式 | execute 必读 |
| `review.md` | review 检查清单 | review 必读 |
| `debug.md` | 流水线失败排查 | debug 必读 |
| `basics.md` | 项目结构 / 工具链 / 学习资源 | 全阶段 按需 |

## 章节索引（按执行场景路由）

| 执行场景 | 必读文件 | 按需文件 |
|---|---|---|
| z-spec 决策 | red-lines.md + basics.md | / |
| dev-review 审查 | review.md + red-lines.md | / |
| z-debug bug | debug.md + operations.md | / |
| z-explore 分析 | basics.md + review.md | / |

## 消费契约（流程 skill 必读 — 强制门禁）

下列为本栈必读范围；同一上下文按[必读资料复用](../../../conventions/habits.md#必读资料复用)补齐，不因再次进入技能而从头重读。

1. 读 `./index.md`（本文件）
2. 按"章节索引"加载必读文件（绝对路径 Read）
3. spec.md 状态追踪段记录"已读 knowledge"清单
4. pre-commit hook 校验记录完整性

子代理派遣时：
- 父 skill 只传 task facts、产物路径与 `knowledge_scope_hint`；子代理自读本 index、`red-lines.md` 与相关 review/operations 文件
- 跨技术栈方法学（rollback drill / blast radius / Critical 上报）参考 `../sre/`

## LLM 判断是否需要读取

- 项目 CLAUDE.md `## 技术栈` 段声明 `gitlab-ci` → **必读**
- 任务涉及 `.gitlab-ci.yml` / GitLab Runner / GitLab CI Variables → **必读**
- 任务用 GitHub Actions → **不读**

## 跨技术栈通用资源（参考）

- `../sre/` — SRE 流程方法学
- `../docker/` — 镜像构建详细模板
- `../kubernetes/` — K8s 部署目标
- `../../../skills/z-deploy/references/gitops-ci-release.md` — 微服务与前后端分离 CI/GitOps 发布模式参考

## 推迟到其他知识库的内容

- 流程红线 #5/#6/#7/#9/#10/#11、共性前置、反方视角、Lite、Critical → 已抽到 `../sre/`
