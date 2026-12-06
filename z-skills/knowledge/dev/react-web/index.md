# React-Web 知识库

## 介绍

本知识库面向 Next.js 14+ App Router C 端开发，覆盖 SSG/SSR/ISR/CSR 渲染策略决策、Server vs Client 组件边界、orval OpenAPI → React Query 数据层、SEO（Metadata / OG / JSON-LD / sitemap / robots）、Core Web Vitals 性能优化、Figma MCP 设计稿读稿与自行设计原则。

- 适用：Next.js 14+ App Router 的 C 端 / 用户端项目（H5 移动端、营销落地页、商城前台、个人中心、博客、企业官网）
- 不适用：管理后台（用 ant-design-pro 知识库）/ 移动原生应用（Flutter）/ 纯架构设计（dev-architect）/ 后端 API 实现（go-zero）/ Vite + React SPA（待独立建库）

## 文件清单（本知识库实际产出的文件）

| 文件 | 内容 | 强 trigger |
|---|---|---|
| `index.md` | 路由 + 文件清单 + 消费契约 | 所有场景必读 |
| `red-lines.md` | 7 条编码红线（🔴 渲染策略 / 手写 fetch / 整页 'use client' / `<img>` / 手写 interface / tasks 决策章节 / Lite 模式自判）| spec 决策 + execute 编码 + review 审查 必读 |
| `operations.md` | 操作步骤（资产扫描 / B 层规划提案 / orval 生成命令 / 编码场景路由）| execute 编码 必读 |
| `patterns.md` | 抽象模式（reuse_existing / abstract_new / no_abstract_yet）+ B 层抽象决策表 + render_strategy_choice 决策模式 | spec 决策 + execute 复用 必读 |
| `review.md` | 自我合理化 / 编码完成自检 / 危险信号 / 反方视角四问 / 与 admin 差异点 | review 审查 必读 |
| `debug.md` | 系统性调试四阶段 + Next.js 常见陷阱（hydration / SSG 降级 / ISR 不更新 / env undefined）| debug 排查 必读 |
| `basics.md` | 技术栈速查 / 项目结构 / Server vs Client 速查 / 数据获取速查 / 渲染策略速查 / Core Web Vitals 速查 | 全阶段 按需 |
| `rendering-strategy.md` | SSG/SSR/ISR/CSR 完整决策树 + 典型场景代码 + 缓存行为备忘 | execute 新建页面 必读 |
| `server-components.md` | Server vs Client 完整规则 + 最小化 Client 边界 + 常见错误对照 + Suspense | execute Server/Client 拆分 必读 |
| `data-fetching.md` | Server fetch / SWR / React Query / Server Actions / 并行加载 / 常见陷阱 | execute 数据获取 必读 |
| `design-principles.md` | C 端设计原则（设计四问 / 字体 / 配色 / 动效 / 布局 / 背景）| execute 自行设计时 必读 |
| `seo.md` | Metadata API / OG / JSON-LD / sitemap / robots / SEO 检查清单 | execute 公开页面 必读 |
| `performance.md` | next/image / next/font / 动态导入 / Suspense / CLS / 列表性能 / Core Web Vitals 检查清单 | execute 性能优化 必读 |
| `orval-setup.md` | orval 安装 / config / 自定义 fetch / 生成命令 / Server vs Client 调用 | execute 接入后端 必读 |

## 章节索引（按执行场景路由）

| 执行场景 | 必读文件 | 按需文件 |
|---|---|---|
| z-spec 决策 | `red-lines.md` + `patterns.md` + `rendering-strategy.md` | `basics.md` / `server-components.md` |
| z-execute 编码（新页面） | `red-lines.md` + `operations.md` + `rendering-strategy.md` + `server-components.md` | `data-fetching.md` / `seo.md` / `performance.md` |
| z-execute 编码（接后端 API） | `red-lines.md` + `operations.md` + `orval-setup.md` + `data-fetching.md` | `server-components.md` |
| z-execute 编码（公开页面 SEO） | `red-lines.md` + `operations.md` + `seo.md` | `performance.md` |
| z-execute 编码（性能优化） | `red-lines.md` + `performance.md` + `server-components.md` | `rendering-strategy.md` |
| z-debug bug | `debug.md` + `red-lines.md` | `rendering-strategy.md`（渲染降级排查）/ `data-fetching.md`（缓存策略） |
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

- 项目 CLAUDE.md `## 技术栈` 段声明 `next.js` / `next` / `react-web` / `app-router` → **必读**
- 任务涉及 `src/app/page.tsx` / `src/app/layout.tsx` / `'use client'` / `next/image` / `next/font` / `generateMetadata` / `generateStaticParams` / `revalidate` / `dynamic = 'force-dynamic'` / `cookies()` from `next/headers` / orval / SWR / React Query 在 Next.js 上下文 → **必读**
- 任务关键词含 Next.js / SSR / SSG / ISR / RSC / Server Component / Client Component / C 端 / H5 / 落地页 / 商城 / 个人中心 / 企业官网 / Core Web Vitals / Figma MCP → **必读**
- 任务涉及管理后台 / Ant Design Pro / 移动 App / 纯架构设计 / 后端 API → **不读**

## 跨技术栈通用资源（参考）

- `../common/architecture-principles.md` — 跨栈分层与组件边界原则
- `../sre/red-lines.md` — 生产发布与回滚红线

## 推迟项（manager 跟踪）

- **`orval-setup.md` 暂留 react-web/**：当前是首次 orval 抽取（dev-frontend-admin 用 `@umijs/openapi`，与 orval 不同）。orval 内容含 next.js Server Component 专用 fetch（cookies + cache: 'no-store'）— 与 next.js 强绑定。**待第 2 个 React 框架知识库（如 vite-react / remix）消费 orval 时**，跑 diff，≥ 70% 同构 → 抽 `dev/orval/`（参 manager v2.1.4 cli-commander 推迟模式）。
- **`design-principles.md` 整合自 Anthropic frontend-design skill**：当前是 C 端 Web 特异适配（next/font / motion/react / Next.js 实现），未来若 Flutter / RN 出现同类设计原则 → 评估抽入 `../common/` 并保留各自语言适配 delta。

---

