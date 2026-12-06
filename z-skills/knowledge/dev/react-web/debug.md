# React-Web 系统性调试指南

热修复分支必读。

> 铁律：**没有完成根因调查，不得提出修复方案。**

## 四阶段流程

### 第一阶段：根因调查

#### 1. 仔细阅读错误信息

Next.js 错误出现在两个地方，分别代表不同的问题层：

| 错误位置 | 含义 |
|---------|------|
| 终端（`next dev` / `next build`） | Server Component 错误、构建时错误、类型错误 |
| 浏览器控制台 | Client Component 错误、hydration 不匹配、运行时错误 |

**Hydration 错误**是 Next.js 最常见的调试难题。错误信息通常是 `Text content did not match` — 关键是找到服务端和客户端渲染不一致的源头。

#### 2. 确认问题属于哪一层

Next.js 数据流有清晰的层级，定位问题先确认在哪一层：

```
渲染策略（SSG/SSR/ISR/CSR）
  → Server Component（async/await 数据获取）
    → Client Component（useState/SWR 交互）
      → 浏览器渲染
```

| 症状 | 先查哪层 |
|------|---------|
| 页面 404 | `src/app/` 路由目录结构是否正确（page.tsx 文件名、动态路由 [param]） |
| 构建时报错 `generateStaticParams` | SSG 页面的数据源在构建时无法访问（API 未部署、环境变量缺失） |
| 页面数据始终为空 | Server Component 的 fetch 是否有正确的 cache/revalidate 配置 |
| 页面闪烁 / hydration error | Server 和 Client 渲染结果不一致（通常是 Date、random、window 等） |
| 用户看到他人数据 | SSG/ISR 页面缓存了用户私有数据（应该用 SSR 或 CSR） |
| `useEffect` 中 fetch 数据不显示 | Client Component 中 SWR/React Query 配置错误，或 API 跨域 |
| 环境变量为 undefined | Client Component 使用了非 `NEXT_PUBLIC_` 前缀的变量 |

#### 3. 检查近期变更

```bash
git log --oneline -10
git diff HEAD~3 -- src/app/ src/components/
```

重点关注：是否改动了 `'use client'` 指令、是否变更了 fetch 的 cache 策略、是否改了 `revalidate` 值。

#### 4. 排除 services 过期

```bash
npx orval --config orval.config.ts
git diff src/services/
```

如果 diff 有变化 → 后端 API 已变更但前端 services 未同步。

#### 5. 渲染策略验证

当页面行为与预期不符时，确认实际渲染策略：

```bash
# 构建后检查每个路由的渲染方式
npm run build
# 输出中 ○ = 静态、λ = 动态、● = ISR
```

常见意外降级：
- SSG 页面中使用了 `cookies()` / `headers()` → 自动降级为 SSR
- `fetch()` 无 `cache` 选项 → Next.js 14+ 默认 `no-store`（每次请求）

### 第二阶段：模式分析

- 在项目中找到**相似的、已正常工作的**页面作为参考
- 逐行对比：渲染策略配置、`'use client'` 边界位置、fetch 选项、metadata 导出
- 检查 Server Component 和 Client Component 的 import 边界是否正确

### 第三阶段：假设验证

- 形成单一假设："我认为 X 是根因，因为 Y"
- 做最小化修改验证（一次只改一个变量）
- 无效 → 形成新假设，不要在上面叠加更多修改

### 第四阶段：实施修复

- 修复根因位置，不在症状处打补丁
- 修复后运行 `npm run build` + `tsc --noEmit` 验证无回归
- 确认构建输出中路由的渲染方式符合预期（○/λ/●）
- 确认修复后再告知用户

## 3 次修复失败 → 上报

如果尝试 3 次修复都没解决，**停下来**告知用户：
- 列出已尝试的 3 种修复及结果
- 说明当前根因判断
- 建议是否需要转入消费架构文档分支（可能涉及渲染策略重新选择）

## Next.js 常见陷阱

| 现象 | 常见根因 |
|------|---------|
| Hydration mismatch | Server/Client 渲染不一致：`Date.now()`、`Math.random()`、`typeof window` 分支、浏览器扩展注入 DOM |
| SSG 页面每次请求都重新渲染 | 页面中使用了 `cookies()` / `headers()` 导致自动降级为 SSR |
| ISR 页面数据不更新 | `revalidate` 值设置过大，或 CDN 缓存未正确配置 |
| `generateMetadata` 数据为空 | metadata 函数中的 fetch 缺少正确的 cache 配置 |
| Client Component 中 env 变量为 undefined | 使用了 `process.env.XXX` 而非 `process.env.NEXT_PUBLIC_XXX` |
| `<Image>` 加载失败 | `next.config.js` 的 `images.remotePatterns` 未配置外部域名 |
| Server Component 中用 `useState` 报错 | 组件缺少 `'use client'` 指令，或应该拆分为 Client 子组件 |
| CSS 样式闪烁 (FOUC) | `next/font` 配置错误，或用了 CSS `@import` 加载字体 |
