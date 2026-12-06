# z-skills

跨宿主（Claude Code、Codex、Antigravity）共用的全栈研发技能包，覆盖 `z-init` / `z-spec` / `z-execute` / `z-debug` / `z-explore` / `z-deploy` 六大工作流。所有内部文档均采用包内相对路径引用，可直接拷贝、入库或分享给团队成员，无本机绝对路径依赖。

## 目录结构

- `skills/z-*`：六大核心工作流技能：
  - `z-init`：存量/旧项目接入体检、旧文档四分类治理与 `AGENTS.md` 单源契约初始化
  - `z-spec` / `z-execute` / `z-debug` / `z-explore` / `z-deploy`：日常需求规格、实施验收、排障复盘、只读调研与盯盘发布
- `conventions/`：共用的工作习惯、机制准入与多模型路由规则（`habits.md` / `mechanism-gate.md` / `model-routing.md`）
- `knowledge/dev/`：按技术栈组织的知识库（默认建议，优先级低于项目约定与 spec，标 🔴 的硬约束始终生效）：
  - **后端与架构**：`spring-cloud/`（Java 17/21+ & Spring Boot 3 / Spring Cloud 微服务与高性能有状态模块规范）、`go-zero/`、`common/`
  - **存储与中间件**：`postgres/`（PostgreSQL / TimescaleDB 与受控版本化迁移规范）、`mysql/`、`redis/`
  - **前端与客户端**：`vue3-web/`（Vue 3 + TS + Vite 响应式 Web/H5 与中后台管理端规范）、`react-web/`、`ant-design-pro/`、`flutter/`
  - **容器、CI/CD 与 SRE**：`docker/`、`kubernetes/`、`gitlab-ci/`、`sre/`

## 安装与挂载方式

### 1. 工作区局部挂载（推荐团队共享或单项目激活）

将 `z-skills` 放入工作区下（如 `<workspace>/z-skills`），执行：

```bash
./install-workspace.sh               # 默认挂载到上级工作区目录
./install-workspace.sh /path/to/ws   # 或挂载到指定工作区目录
./install-workspace.sh --uninstall   # 移除工作区挂载
```

脚本会在目标工作区生成 `.agents/skills.json`、`.agents/skills/z-*` 与 `.claude/skills/z-*` 软链接。

### 2. 本机全局安装

```bash
./install.sh               # 注册 ~/.z-skills 及 Claude / Codex / Antigravity 全局 z-* 技能
./install.sh --uninstall   # 移除本脚本创建的全局软链接与配置项
```

所有技能统一使用 `z-*` 独立命名空间，全局安装采用增量追加方式，不会覆盖宿主中已安装的其他技能。

## 项目级路由规则示例

在需要启用 `z-skills` 的项目或工作区的 `AGENTS.md` / `CLAUDE.md` / `.agents/rules/z-skills.md` 中添加：

> 存量项目首次接入或重整旧规范时先用 `z-init`。新增功能或改变业务行为，且尚无已确认方案时，先用 `z-spec`。确认书面或对话方案并要求开工时，用 `z-execute`，无需再次确认。修复已发生的故障用 `z-debug`，只读调研用 `z-explore`，发布用 `z-deploy`。

## 团队分享与跨环境适配说明

1. **自定义模型映射**：技能正文仅引用抽象角色（`architect` / `deep-coder` / `standard-coder` / `scout` / `reviewer`），不散写具体模型名。接收方若订阅的模型版本或宿主不同，仅需按自身环境修改 `conventions/model-routing.md` 一张表即可全局生效。
2. **操作系统与符号链接要求**：
   - **macOS / Linux / WSL**：直接运行 `./install.sh` 或 `./install-workspace.sh` 即可（脚本会自动校验并重建 `skills/z-*/{conventions,knowledge}` 内部相对软链，防止压缩包传输丢失软链）。
   - **原生 Windows（非 WSL）**：需在系统设置中开启「开发者模式」（允许非管理员创建符号链接），并在克隆前执行 `git config --global core.symlinks true`，通过 Git Bash 运行安装脚本。
