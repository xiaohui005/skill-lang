# 性能规范

## Core Web Vitals 目标

| 指标 | 含义 | 目标值 |
|------|------|--------|
| **LCP**（最大内容绘制） | 页面主要内容多快可见 | < 2.5s |
| **CLS**（布局偏移） | 页面加载时内容是否跳动 | < 0.1 |
| **INP**（交互响应） | 点击/输入响应时间 | < 200ms |

---

## next/image（图片优化）

**所有图片必须用 `<Image>` from `next/image`：**

```tsx
import Image from 'next/image';

// 首屏图片（会直接影响 LCP）加 priority
<Image
  src="/hero.jpg"
  alt="首页主视觉"
  width={1440}
  height={600}
  priority          // 预加载，不懒加载
  className="w-full"
/>

// 非首屏图片（默认懒加载，无需额外配置）
<Image
  src={product.image}
  alt={product.name}
  width={320}
  height={320}
  className="rounded-lg"
/>

// 填充容器（需要容器有明确尺寸）
<div className="relative h-64">
  <Image
    src={banner.image}
    alt={banner.title}
    fill
    className="object-cover"
  />
</div>
```

**为什么不能用 `<img>`？**
- `next/image` 自动转换为 WebP（体积减少 30-50%）
- 自动懒加载（节省带宽）
- 自动根据设备分辨率提供合适尺寸
- 防止 CLS（保留图片空间，避免布局跳动）

**外部图片域名配置：**

```ts
// next.config.ts
const nextConfig = {
  images: {
    remotePatterns: [
      {
        protocol: 'https',
        hostname: 'cdn.example.com',
      },
    ],
  },
};
```

---

## next/font（字体优化）

**所有字体必须通过 `next/font` 加载：**

```ts
// app/fonts.ts
import { Playfair_Display, DM_Sans } from 'next/font/google';

export const playfair = Playfair_Display({
  subsets: ['latin'],
  variable: '--font-display',
  display: 'swap',    // 字体加载期间先显示备用字体，不闪白
});

export const dmSans = DM_Sans({
  subsets: ['latin'],
  variable: '--font-body',
  display: 'swap',
});
```

```tsx
// app/layout.tsx
import { playfair, dmSans } from './fonts';

export default function RootLayout({ children }) {
  return (
    <html lang="zh-CN" className={`${playfair.variable} ${dmSans.variable}`}>
      <body className="font-body">{children}</body>
    </html>
  );
}
```

**为什么不能用 CSS `@import`？**
- `@import` 产生额外网络请求，延迟字体加载
- 导致 CLS（布局偏移）：文字从系统字体切换到自定义字体时发生跳动
- `next/font` 在构建时预载字体，自托管，零外部请求

---

## 代码分割（动态导入）

组件 JS Bundle 过大时，用动态导入延迟加载：

```tsx
import dynamic from 'next/dynamic';

// 延迟加载重型组件（地图、富文本编辑器、图表库等）
const MapComponent = dynamic(() => import('./MapComponent'), {
  loading: () => <div className="h-64 animate-pulse bg-gray-100 rounded" />,
  ssr: false, // 地图类组件通常需要关闭 SSR
});

const RichTextEditor = dynamic(() => import('./RichTextEditor'), {
  loading: () => <TextareaFallback />,
  ssr: false,
});
```

**何时使用动态导入：**
- 组件 JS > 50KB 且非首屏可见
- 需要浏览器特定 API 的组件（需要 `ssr: false`）
- 模态框、抽屉等不立即显示的组件
- 图表、地图、富文本编辑器等重型三方库

---

## Suspense 边界

用 Suspense 让页面部分内容先显示，异步内容后加载：

```tsx
// app/page.tsx
import { Suspense } from 'react';

export default function HomePage() {
  return (
    <main>
      {/* 立即渲染，不等待数据 */}
      <HeroSection />

      {/* 等 ProductList 数据加载时，先显示骨架屏 */}
      <Suspense fallback={<ProductGridSkeleton />}>
        <ProductList />
      </Suspense>

      {/* 等 Reviews 加载时，先显示占位 */}
      <Suspense fallback={<ReviewsSkeleton />}>
        <UserReviews />
      </Suspense>
    </main>
  );
}
```

**不加 Suspense 的后果：** 整个页面等所有数据加载完才开始渲染，用户看到白屏。

---

## 避免 CLS（布局偏移）

```tsx
// ❌ 会导致 CLS：图片加载前无尺寸，加载后页面跳动
<img src={product.image} alt="..." />

// ✅ 不会 CLS：next/image 预留图片空间
<Image src={product.image} alt="..." width={320} height={320} />

// ❌ 会导致 CLS：字体加载后文字大小变化
@import url('https://fonts.googleapis.com/...');

// ✅ 不会 CLS：next/font 自托管，display: 'swap' 平滑切换
import { Inter } from 'next/font/google';

// ❌ 会导致 CLS：广告/横幅加载后挤占内容
<div>{ad ? <AdBanner /> : null}</div>

// ✅ 不会 CLS：预留广告空间
<div className="min-h-[90px]">{ad ? <AdBanner /> : <AdPlaceholder />}</div>
```

---

## 列表性能

**分页（超过 100 条数据时必须）：**

```tsx
// URL 参数驱动分页（支持 SSR/SSG）
export default async function ProductsPage({
  searchParams,
}: {
  searchParams: { page?: string };
}) {
  const page = Number(searchParams.page) || 1;
  const { list, total } = await getProducts({ page, pageSize: 20 });

  return (
    <>
      <ProductGrid products={list} />
      <Pagination total={total} current={page} pageSize={20} />
    </>
  );
}
```

**虚拟滚动（长列表但无分页场景）：**
对于需要展示全量数据且超过 200 条的列表，使用 `@tanstack/virtual`。

---

## 性能检查清单

- [ ] 首屏图片有 `priority` 属性
- [ ] 所有图片用 `next/image`，无 `<img>` 标签
- [ ] 字体用 `next/font`，无 `@import` 语句
- [ ] 重型组件（> 50KB，非首屏）用 `dynamic()` 懒加载
- [ ] 异步 Server Component 有 `<Suspense>` 边界
- [ ] 列表页超过 100 条数据时有分页
- [ ] 图片有明确的 `width` 和 `height`（防 CLS）
- [ ] 外部图片域名在 `next.config.ts` 的 `remotePatterns` 中配置
