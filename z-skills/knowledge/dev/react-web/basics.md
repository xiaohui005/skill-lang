# React-Web 基础信息

详细规则在各主题文件，本文件只放速查表。

## 一、技术栈速查

| 维度 | 选型 |
|------|------|
| 框架 | Next.js 14+ App Router |
| 语言 | TypeScript（strict 模式）|
| 样式 | Tailwind CSS（推荐）/ CSS Modules / CSS-in-JS（按团队选型）|
| 数据层 | orval（OpenAPI → TS 类型 + React Query hooks）|
| 客户端状态 | React Query（推荐）/ SWR（轻量替代）|
| 表单提交 | Server Actions（推荐）/ React Query mutation |
| 字体加载 | `next/font`（强制，禁 `@import`）|
| 图片处理 | `next/image`（红线 #4 强制）|
| 动效 | Motion（`motion/react`）|

## 二、项目结构约定

```
src/
├── app/                    # Next.js App Router
│   ├── layout.tsx          # 根 layout（必有 metadataBase + title.template）
│   ├── page.tsx            # 首页
│   ├── products/
│   │   ├── page.tsx        # 列表页
│   │   └── [id]/
│   │       ├── page.tsx    # 详情页（Server Component）
│   │       ├── opengraph-image.tsx  # 动态 OG 图片
│   │       └── components/
│   │           └── AddToCartButton.tsx  # Client Component（'use client'）
│   ├── sitemap.ts          # SEO Sitemap
│   ├── robots.ts           # SEO robots.txt
│   └── providers.tsx       # 全局 Provider（QueryClient 等，'use client'）
├── components/             # 跨页面共享组件
├── hooks/                  # 自定义 hooks
├── lib/
│   ├── api-client.ts       # 浏览器端 fetch 封装（orval mutator）
│   └── server-api-client.ts # Server Component 专用（cookies）
├── services/               # ⚠️ orval 生成，禁手改
│   ├── productController.ts
│   └── model/              # 类型定义
├── utils/                  # 纯函数工具
└── styles/
    └── tokens.css          # 设计 token（颜色/字体/间距/圆角）
```

## 三、Server vs Client 速查表

**默认是 Server Component，除非满足以下条件才加 `'use client'`**：

| 需要 | 才用 Client Component |
|------|-----------------------|
| `useState` / `useReducer` 等状态 | ✓ |
| `useEffect` / `useRef` 等生命周期 | ✓ |
| 事件处理（onClick、onChange 等） | ✓ |
| 浏览器 API（localStorage、navigator、window） | ✓ |
| 第三方仅支持客户端的库（地图、富文本编辑器） | ✓ |

> 详细规则与边界案例见 `server-components.md`。两者保持同步（速查表内容不带 reasoning，详细规则在主题文件）。

## 四、数据获取速查表

| 场景 | 方式 | 写在哪里 |
|------|------|----------|
| 页面初始数据（服务端渲染） | Server Component `async/await fetch` | `page.tsx` |
| 用户认证相关数据 | Server Component + `cookies()` | `page.tsx` |
| 用户交互触发的请求 | SWR 或 React Query `useQuery` | Client Component |
| 表单提交、数据写入 | Server Actions | `actions.ts` |
| 多接口聚合加载 | `Promise.all` | Server Component |
| 需要乐观更新的操作 | React Query `useMutation` | Client Component |
| 实时轮询 | SWR `refreshInterval` | Client Component |

> 详细用法和示例见 `data-fetching.md`

## 五、渲染策略速查（详细决策树见 `rendering-strategy.md`）

| 场景 | 策略 | Next.js 实现 |
|------|------|------------|
| 内容固定，需 SEO | SSG | 默认 / `generateStaticParams` |
| 内容更新需 SEO | ISR | `export const revalidate = 60` |
| 用户私有需 SEO | SSR | `export const dynamic = 'force-dynamic'` |
| 登录后访问无 SEO | CSR | `'use client'` + SWR/React Query |

## 六、Core Web Vitals 目标速查

| 指标 | 含义 | 目标值 |
|------|------|--------|
| LCP | 最大内容绘制 | < 2.5s |
| CLS | 布局偏移 | < 0.1 |
| INP | 交互响应 | < 200ms |

> 详细优化清单见 `performance.md`

## 七、产出路径

| 产出物 | 路径 |
|--------|------|
| 编码 | `src/app/` + `src/components/` |
| openapi 来源 | `docs/backend-api/{entry}-api.json`（新规范）/ `docs/openapi.json`（旧项目）|
| services 输出 | `src/services/`（orval 生成）|

## 八、学习资源

- Next.js App Router 官方文档：https://nextjs.org/docs/app
- React Server Components 介绍：https://react.dev/reference/rsc/server-components
- orval 文档：https://orval.dev
- TanStack Query：https://tanstack.com/query
- Web Vitals：https://web.dev/vitals
- Anthropic frontend-design skill（design-principles 来源）
