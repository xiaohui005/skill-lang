# 渲染策略完整指南

## 决策树

```mermaid
flowchart TD
    Start([页面需求]) --> Q1{需要 SEO？<br/>会被搜索引擎收录？}
    Q1 -->|否| Q2{需要实时/频繁交互？}
    Q2 -->|是| CSR["CSR<br/>'use client' + SWR/React Query"]
    Q2 -->|否| CSR
    Q1 -->|是| Q3{内容是否固定？<br/>或变化极慢？}
    Q3 -->|是| SSG["SSG<br/>默认 / generateStaticParams"]
    Q3 -->|否| Q4{内容是否用户相关？<br/>（登录后才有意义）}
    Q4 -->|是| SSR["SSR<br/>dynamic = 'force-dynamic'"]
    Q4 -->|否| Q5{可接受短暂数据过期？<br/>（如1分钟内）}
    Q5 -->|是| ISR["ISR<br/>revalidate = 60"]
    Q5 -->|否| SSR
```

## 策略详解

### SSG（静态生成）

**适用场景：** 内容固定或变化很慢，需要 SEO

```tsx
// app/blog/[slug]/page.tsx
// 不写任何 dynamic 配置 = 默认 SSG

// 动态路由需要告诉 Next.js 有哪些路径
export async function generateStaticParams() {
  const posts = await getAllPosts();
  return posts.map((post) => ({ slug: post.slug }));
}

export default async function BlogPost({ params }: { params: { slug: string } }) {
  const post = await getPost(params.slug); // 构建时执行一次，之后是静态文件
  return <article>{post.content}</article>;
}
```

**优点：** 极速响应（CDN 直接返回），SEO 友好
**缺点：** 内容更新需要重新构建

### ISR（增量静态再生）

**适用场景：** 需要 SEO，内容会更新但不需要实时

```tsx
// app/news/page.tsx
export const revalidate = 60; // 60 秒后重新验证（后台重建页面）

export default async function NewsPage() {
  const news = await getLatestNews(); // 最多 60 秒过期
  return <NewsList news={news} />;
}
```

**优点：** 兼顾性能和内容时效性
**缺点：** 内容更新有延迟（最长 revalidate 秒数）

**按需重验证（推荐）：**
```tsx
// 在 Server Action 或 Route Handler 里，更新数据后立刻触发重建
import { revalidatePath } from 'next/cache';
revalidatePath('/news');
```

### SSR（服务端渲染）

**适用场景：** 用户相关内容需要 SEO，或数据必须实时

```tsx
// app/user/[id]/page.tsx
export const dynamic = 'force-dynamic'; // 每次请求都重新渲染

export default async function UserProfile({ params }) {
  const user = await getUser(params.id); // 每次请求实时获取
  return <Profile user={user} />;
}
```

**适用场景：** 用户个人主页、需要 SEO 的实时数据页面
**注意：** 比 SSG/ISR 慢，每次请求都要运行服务端代码

### CSR（客户端渲染）

**适用场景：** 无 SEO 需求，需要复杂交互或实时数据

```tsx
// components/UserDashboard.tsx
'use client';
import useSWR from 'swr';

export default function UserDashboard() {
  const { data, isLoading } = useSWR('/api/dashboard', fetcher);
  if (isLoading) return <Loading />;
  return <Dashboard data={data} />;
}
```

**适用场景：** 个人中心（登录后）、实时聊天、数据看板

## 混合模式（最常见的 C 端场景）

**电商首页：SSG 外壳 + CSR 动态内容**

```tsx
// app/page.tsx（SSG）
export default async function Home() {
  const banners = await getBanners(); // 构建时获取，可以 ISR 更新
  return (
    <>
      <Banner banners={banners} />          {/* 静态，SSG */}
      <Suspense fallback={<Loading />}>
        <RecommendProducts />               {/* CSR，用户相关推荐 */}
      </Suspense>
      <FlashSaleCountdown />               {/* CSR，实时倒计时 */}
    </>
  );
}
```

## 缓存行为备忘

| 操作 | 默认缓存行为 |
|------|------------|
| Server Component `fetch(url)` | 永久缓存（等同 SSG） |
| `fetch(url, { next: { revalidate: 60 } })` | 60 秒缓存（ISR 效果） |
| `fetch(url, { cache: 'no-store' })` | 不缓存（等同 SSR） |
| `export const dynamic = 'force-dynamic'` | 整个路由不缓存 |
| Client Component `useSWR` | SWR 自己管理缓存 |
