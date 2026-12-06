# Ant Design Pro 知识库

## 介绍

本知识库面向 Ant Design Pro v5 + `@umijs/max` 4.x 管理端开发，覆盖 ProTable / ProForm 系列编码规范、openapi 端到端工作流（go-zero 后端 → `@umijs/openapi` → `src/services/api/`）、三层权限体系、组件层级与选择规范、forceRender / access 等典型陷阱。

- 适用：使用 Ant Design Pro / Umi Max 的后台管理系统项目
- 不适用：纯 React / Next.js（C 端）/ 移动端 / 普通 antd 项目（无 Pro 组件 / 无 umi）

## 文件清单（本知识库实际产出的文件）

| 文件 | 内容 | 强 trigger |
|---|---|---|
| `index.md` | 路由 + 文件清单 + 消费契约 | 所有场景必读 |
| `red-lines.md` | 7 条编码红线（🔴 含 services 纪律 / 组件纪律 / 类型纪律 / forceRender / access 双向约束）| spec 决策 + execute 编码 + review 审查 必读 |
| `operations.md` | 操作步骤 — spec 读取 / 字段对齐 / 资产扫描 / 规划提案 / tasks.md / services 生成 / 编码 | execute 编码 必读 |
| `review.md` | 自我合理化 / 编码完成自检 / 危险信号 / 反方视角四问 | review 审查 必读 |
| `debug.md` | 系统性调试四阶段 + ADP 常见陷阱表 | debug 排查 必读 |
| `basics.md` | 技术栈速查 / 关键目录约定 / 三层权限 / 组件层级 / 学习资源 | 全阶段 按需 |
| `pro-table.md` | ProTable 完整用法（列配置 / valueEnum / 搜索 / 行选择 / 工具栏 / 树形 / 展开行）| execute 列表页 必读 |
| `pro-form.md` | ProForm 系列完整用法（ModalForm / DrawerForm / StepsForm / 联动 / 验证 / forceRender 反例）| execute 表单 必读 |
| `component-selection.md` | 组件选择完整规范（Modal / Drawer / 独立页面决策树 / 表单项映射 / 边界情况）| spec 决策 + execute 必读 |
| `access-control.md` | 三层权限体系 / access.ts / useAccess / `<Access>` / 反例 | execute 涉及权限时 必读 |
| `response-adapter.md` | app.tsx 拦截器解包规则 / ProTable request 适配 | execute 数据访问 必读 |
| `charts.md` | @ant-design/plots（Line / Column / Pie / Area + 配置）| execute 图表/看板 必读 |
| `ai-components.md` | @ant-design/x（Bubble / Sender / Conversations）| execute AI 对话场景 必读 |
| `templates/protable-list.tsx` | 完整列表页代码模板 | 新建列表页时复制 |
| `templates/modal-form.tsx` | 新建/编辑弹窗代码模板 | 新建表单时复制 |
| `templates/app.tsx` | 运行时配置模板（含 responseInterceptors）| 新项目初始化时复制 |
| `templates/routes.ts` | 路由配置模板 | 新增路由时参考 |
| `templates/access.ts` | 权限定义模板 | 新增权限时参考 |

## 章节索引（按执行场景路由）

| 执行场景 | 必读文件 | 按需文件 |
|---|---|---|
| z-spec 决策 | `red-lines.md` + `component-selection.md` + `basics.md` | `pro-table.md` / `pro-form.md` |
| z-execute 编码（列表页）| `red-lines.md` + `operations.md` + `pro-table.md` + `response-adapter.md` | `templates/protable-list.tsx` |
| z-execute 编码（表单）| `red-lines.md` + `operations.md` + `pro-form.md` + `response-adapter.md` | `templates/modal-form.tsx` |
| z-execute 编码（图表 / 看板）| `red-lines.md` + `operations.md` + `charts.md` | / |
| z-execute 编码（AI 对话）| `red-lines.md` + `operations.md` + `ai-components.md` | / |
| z-execute 涉及权限 | `red-lines.md` + `operations.md` + `access-control.md` + `templates/access.ts` + `templates/routes.ts` | / |
| z-debug bug | `debug.md` + `red-lines.md` + `response-adapter.md` | `pro-form.md`（forceRender 反例）/ `access-control.md` |
| z-explore 分析 | `review.md` + `basics.md`（轻量审查模式）| / |

## 消费契约（强制门禁 — 流程 skill 必读）

下列为本栈必读范围；同一上下文按[必读资料复用](../../../conventions/habits.md#必读资料复用)补齐，不因再次进入技能而从头重读。

1. 读 `./index.md`（本文件）
2. 按"章节索引"加载必读文件（绝对路径 Read）
3. spec.md 状态追踪段记录"已读 knowledge"清单（含路径 + 时间戳）
4. pre-commit hook 校验记录完整性（lint L12，阶段 5.3 接入）

子代理派遣时：
- 派遣方传 task facts + knowledge_scope_hint，子代理按 B+ 自读所需 knowledge

## LLM 判断是否需要读取

- 项目 CLAUDE.md `## 技术栈` 段声明 `ant-design-pro` / `umi` / `@umijs/max` → **必读**
- 任务涉及 `config/routes.ts` / `src/access.ts` / `src/app.tsx` / `src/services/api/` / `*.tsx` 含 `ProTable` / `ProForm` / `ModalForm` / `DrawerForm` / `ProCard` / `ProDescriptions` → **必读**
- 任务关键词含 Ant Design Pro / 后台管理 / 管理端 / 数据看板 / 内容审核 / ProTable / ProForm / ModalForm / DrawerForm / valueEnum / openapi.json / `@umijs/openapi` → **必读**
- 任务涉及 C 端 / H5 / 落地页 / 商城前台 / 移动端 / 纯 antd 无 Pro / Next.js → **不读**

## 跨技术栈通用资源（参考）


## 推迟项（manager 跟踪）


---

