# React-Web 编码红线

任何分支开始前不可违反。

## 主表

| # | 规则 | 强度 | 违反后果 | 适用场景 |
|---|------|------|---------|----------|
| 1 | 跳过渲染策略决策直接写页面 → 每个新页面必须先确定 SSG/SSR/ISR/CSR | 🔴 硬约束 | 渲染降级 / 缓存策略错乱 / 用户私有数据被全局缓存泄露 | 所有新页面（含 page.tsx 头部需明确 `// strategy: ...` 注释或导出 `revalidate` / `dynamic`）|
| 2 | 手写 API 请求函数（`fetch('/api/xxx')` / `axios.get`）→ 必须通过 orval 生成 services | 🔴 硬约束 | 类型与后端漂移 / 字段定义重复 / 接口变更无法自动同步 | 所有新增 API 调用；`src/services/` 下生成文件不可手改 |
| 3 | 整个 `page.tsx` 标为 `'use client'` → 最小化 Client 边界，只有交互部分用 Client Component | 🔴 硬约束 | 放弃 Server Component 优势 / JS Bundle 膨胀 / SEO 失效 / 失去 SSG/SSR 加速 | 所有 page.tsx；含 useState/onClick 时拆出独立 Client 子组件 |
| 4 | 用 `<img>` 标签展示图片 → 必须用 `next/image`（自动 WebP、懒加载、LCP 优化）| 🔴 硬约束 | LCP 退化 / CLS 抖动 / 流量浪费 / Core Web Vitals 不达标影响 SEO | 所有图片展示；首屏图片需加 `priority` |
| 5 | 手写完整 `interface XxxItem { ... }` → 必须用 `API.XxxItem` 占位| 🔴 硬约束 | 字段定义与后端 openapi.json 漂移；orval 生成类型未被消费 | 所有新增组件 props / hooks 返回值类型涉及后端字段时 |
| 6 | tasks.md 不写「关键设计决策」/「设计决策」/「实施决策」章节 | 🔴（v3 流程）| 决策属 spec 层；写入 tasks 会污染交付分层；lint L9（error 级）阻止 commit | 所有 tasks.md 编写阶段；决策回 dev-architect § Patch 分支累积 deltas.md |
| 7 | 不允许 AI 自主判定为「小改动」绕 spec 流程 | 🔴（v3 流程）| 跳过 spec → tasks → review → 人工确认硬关卡，破坏闭环治理 | Lite 模式只接受用户**明文声明**；模型推断"应该是小改动"必须走完整分支 |

## 红线演化背景

- **#5 与 admin 对齐**: dev-frontend-admin 引入 `API.XxxItem` 占位规则，dev-frontend-web 引入
- **#6 / #7 **: 5 层防御重构后强制 spec 决策与 execute 编码分离，避免事后合理化
- **Lite 模式硬约束**: 红线 #7 明确"AI 不自主判定 Lite"——只接受用户**明文声明**进入 Lite 模式（参 `../sre/red-lines.md` #6 跨技术栈共性约束）

## reviewer 派遣清单

派遣 code-reviewer 时**强制注入本红线路径提示**，子代理按以下规则定级：

| 红线 | 违反 → 级别 |
|------|-------------|
| #1 渲染策略缺失 | Critical（涉及缓存策略 / 数据安全）|
| #2 手写 fetch | Major（直接修复重 review）|
| #3 整页 'use client' | Major（拆 Client 子组件）|
| #4 `<img>` 标签 | Major（替换为 next/image）|
| #5 手写 interface | Major（替换为 API.XxxItem）|
| #6 tasks 含决策章节 | Critical（污染分层，需删除并回 dev-architect § Patch）|
| #7 AI 自判 Lite | Critical（用户未明文声明 → 阻断流程，回主分支）|

服务端密钥泄露（Client Component 使用非 `NEXT_PUBLIC_` 前缀的 `process.env.XXX`）虽未列入红线主表，但 code-reviewer §C 检查项中视为 **Critical**。
