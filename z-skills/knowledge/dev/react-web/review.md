# React-Web Review 检查清单

收口审查通用门禁见 `../../../skills/z-execute/SKILL.md` `§ 收口审查` 与 `../../../conventions/mechanism-gate.md`，本文列出 React / Next.js Web 特异检查项。

## 一、常见的自我合理化（10 条）

| 借口 | 现实 |
|------|------|
| "tasks.md 太简单了，这几个页面我直接知道怎么做" | tasks.md 是沟通文档和 review 关卡，不是给自己看的 |
| "用户已经说清楚了，不用再澄清" | 口头描述经常缺少渲染策略和 SEO 需求，必须确认后再写 tasks.md |
| "先编码再补 tasks.md" | 编码后的 tasks.md 是事后合理化，不是执行计划 |
| "这个页面不需要 SEO，用 CSR 就行" | 你确认过了吗？大多数 C 端页面都有潜在的 SEO 价值，不确定就问 |
| "接口结构我已经知道了，直接 fetch 更快" | orval 生成的类型是和后端同步的硬保证，成本极低，不要绕过 |
| "整个页面加 'use client' 更省事" | Server Components 是 Next.js 的核心优势 — 放弃它等于把 Next.js 当 React SPA 在用 |
| "用 `<img>` 就行，图片不是性能瓶颈" | `next/image` 自动 WebP 转换、懒加载、尺寸裁切，LCP 直接相关 |
| "Inter 字体挺好看的" | Inter 是没有辨识度的通用字体，C 端页面需要品牌感，用它等于放弃视觉差异化 |
| "Figma 数据已经在上下文了，先写组件结构" | 跳过 token 提取导致颜色值硬编码散落全文件，改主题时要全局替换 |
| "性能优化等上线后再说" | Core Web Vitals 影响 Google 排名，性能是 C 端 SEO 的组成部分，不是事后工作 |

## 二、编码完成自检表

每个完整功能块编码完成后跑此清单（code-reviewer 子代理对照执行）：

### 渲染策略合规

- [ ] 每个页面是否有明确的渲染策略实现（SSG/ISR: revalidate、SSR: dynamic、CSR: 'use client'）
- [ ] SSG/ISR 页面是否误用了 `cookies()` / `headers()`（会导致降级为 SSR）
- [ ] 用户私有数据是否被全局缓存（应 `cache: 'no-store'` 或 `dynamic = 'force-dynamic'`）

### Server/Client 边界

- [ ] 是否有整个 `page.tsx` 标为 `'use client'`（红线 #3 — 应最小化 Client 边界）
- [ ] Server Component 中是否使用了 `useState` / `useEffect`（应拆为 Client Component）
- [ ] Client Component 中是否使用了 `process.env.XXX`（非 `NEXT_PUBLIC_`）— **Critical** 服务端密钥泄露

### Services 合规

- [ ] API 调用是否来自 orval 生成的 services（红线 #2 — 而非手写 fetch / axios）
- [ ] 是否修改了 `src/services/` 下的生成文件（不允许）
- [ ] 类型是否使用 orval 生成的类型（红线 #5 — 而非手写 interface）

### SEO

- [ ] 公开页面是否有 `generateMetadata`（title / description / OG）
- [ ] 根 `layout.tsx` 是否有 `metadataBase` + `title.template`
- [ ] 动态页面的 `generateMetadata` 是否获取了真实数据（而非硬编码）

### 资源加载

- [ ] 图片是否使用 `next/image`（红线 #4 — 而非 `<img>`）
- [ ] 首屏图片是否加了 `priority` prop
- [ ] 字体是否使用 `next/font`（而非 CSS `@import`）

### 设计实现与真实交互几何

- [ ] 有 Figma 设计稿的页面：颜色/字体/间距是否使用 CSS 变量（而非硬编码 hex/px）
- [ ] 自行设计的页面：是否避免了"AI 感"组合（Inter + 蓝色按钮 + 紫色渐变）
- [ ] 涉及 `contenteditable` / 富文本 / 格式化受控输入时，是否在真实 `compositionstart` → `compositionend`（IME 组合输入）事件流下验证不丢字、不乱光标
- [ ] 修改尺寸、定位、弹层或主题 Token 后，是否基于生产 `build` 产物在真实视口下核验过计算几何（如 `getBoundingClientRect()` 无溢出、裁切或错位）

### 代码质量

- [ ] 是否有未处理的 Promise
- [ ] 是否有硬编码的 API 路径字符串
- [ ] 路由约定文件是否完整（`loading.tsx`、`error.tsx`）

## 三、危险信号

| 信号 | 含义 |
|------|------|
| 整个 page.tsx 标为 `'use client'` | 放弃 Server Component，违反红线 #3 |
| 多个组件出现相同字面量字符串（如 "下架"/"在售"）| 字典未抽离，应用 `src/services/dict.ts` 集中管理 |
| Client Component 内出现 `process.env.SECRET_KEY` | 服务端密钥泄露到客户端 Bundle — Critical |
| `generateStaticParams` 函数体内调用了未部署的 API | 构建时 fetch 失败 → SSG 构建失败 |
| 同一渲染策略页面散落多处不同 revalidate 值 | 缓存策略不一致，应统一 |
| `cookies()` 在 SSG 标记的页面内 | 会触发自动降级为 SSR，与意图冲突 |
| 多次 `useEffect(() => { fetch(...) }, [])` | 应改为 SWR / React Query 或上提到 Server Component |

## 四、反方视角四问

每完成一个完整功能块，对自己的实现做反方视角追问：

1. **如果用户在大流量场景下访问，本页会不会因为渲染策略错误导致 SSR 雪崩？**
2. **本页字段类型变化时，前端能不能在编译期发现（即 orval 类型链路是否完整）？**
3. **Client Component 边界是否真的"最小"？还是只是把整页拆成两个 Client 组件？**
4. **用户首次打开本页时的 LCP 元素是什么？我有没有为它加 `priority`？**

任一问回答不出 → 触发独立 reviewer 复核（见 `../../../skills/z-execute/SKILL.md` `§ 收口审查`）。

## 五、与 dev-frontend-admin 的差异点提醒

| 维度 | react-web | ant-design-pro |
|------|-----------|----------------|
| 渲染策略决策 | 必须（红线 #1）| 不适用（管理后台默认 CSR）|
| 数据层工具 | orval | `@umijs/openapi` |
| 表单组件 | 项目自定义 + 原生 form | ProForm / ModalForm / DrawerForm |
| 列表组件 | 自定义 + 分页器 | ProTable |
| SEO | 必须（公开页面）| 不适用 |
| 字体加载 | next/font 强制 | antd 内置默认即可 |
| 图片优化 | next/image 强制（红线 #4）| antd Image / 普通 img 可接受 |

跨端通用的契约一致性、机制准入与回归检查项统一遵循 `../../../skills/z-execute/SKILL.md` `§ 收口审查`。
