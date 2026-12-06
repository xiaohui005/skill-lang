# 数据获取策略

## 选择指南

| 场景 | 方式 | 放在哪里 |
|------|------|----------|
| 页面初始数据（SEO 页面） | Server Component `async fetch` | `page.tsx` |
| 用户认证相关数据 | Server Component + `cookies()` | `page.tsx` |
| 交互触发的请求 | SWR 或 React Query `useQuery` | Client Component |
| 表单提交、数据写入 | Server Actions | `actions.ts` |
| 多接口并行加载 | `Promise.all` | Server Component |
| 需要乐观更新的操作 | React Query `useMutation` | Client Component |
| 实时轮询 | SWR `refreshInterval` | Client Component |

---

## 1. Server Component 直接 fetch（推荐用于初始数据）

Server Component 可以直接 `async/await`，Next.js 会根据缓存配置决定渲染时机：

```tsx
// app/products/page.tsx
export default async function ProductsPage({
  searchParams,
}: {
  searchParams: { page?: string; category?: string };
}) {
  const page = Number(searchParams.page) || 1;

  // ISR：60 秒缓存
  const products = await fetch(`${process.env.API_URL}/products?page=${page}`, {
    next: { revalidate: 60 },
  }).then(r => r.json());

  return <ProductGrid products={products.list} total={products.total} />;
}
```

**缓存控制：**
```tsx
// SSG（永久缓存，构建时生成）
fetch(url)                                    // 默认
fetch(url, { cache: 'force-cache' })          // 明确指定

// ISR（定时重新验证）
fetch(url, { next: { revalidate: 60 } })      // 60 秒

// SSR（不缓存，每次请求执行）
fetch(url, { cache: 'no-store' })             // 不缓存
```

---

## 2. React Query（推荐用于 Client 端交互数据）

orval 配置 `client: 'react-query'` 后，自动生成 hooks：

```tsx
// Client Component
'use client';
import { useGetUserOrders } from '@/services/orderController';

export function OrderList() {
  const { data, isLoading, isError, refetch } = useGetUserOrders({
    page: 1,
    pageSize: 10,
  });

  if (isLoading) return <OrderSkeleton />;
  if (isError) return <ErrorState onRetry={refetch} />;

  return <Orders data={data!} />;
}
```

**手动写 useQuery（当需要自定义逻辑时）：**
```tsx
'use client';
import { useQuery } from '@tanstack/react-query';
import { getProduct } from '@/services/productController';

export function ProductDetail({ id }: { id: string }) {
  const { data } = useQuery({
    queryKey: ['product', id],
    queryFn: () => getProduct(id),
    staleTime: 5 * 60 * 1000, // 5 分钟内不重新请求
  });

  return <div>{data?.name}</div>;
}
```

**需要在 app 根部添加 Provider：**
```tsx
// app/providers.tsx
'use client';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';

const queryClient = new QueryClient();

export function Providers({ children }: { children: React.ReactNode }) {
  return (
    <QueryClientProvider client={queryClient}>
      {children}
    </QueryClientProvider>
  );
}
```

---

## 3. SWR（轻量替代，适合简单场景）

```tsx
'use client';
import useSWR from 'swr';

const fetcher = (url: string) => fetch(url).then(r => r.json());

export function UserProfile() {
  const { data, error, isLoading } = useSWR('/api/user/profile', fetcher, {
    refreshInterval: 30000,  // 30 秒自动刷新
  });

  if (isLoading) return <Skeleton />;
  if (error) return <div>加载失败</div>;

  return <Profile user={data} />;
}
```

**SWR vs React Query 选择：**
- 简单读取 + 自动刷新 → SWR（更轻量）
- 需要 mutations、乐观更新、复杂缓存策略 → React Query

---

## 4. Server Actions（表单提交和数据写入）

Server Actions 让表单提交直接在服务端执行，不需要 API Route：

```ts
// app/products/actions.ts
'use server';
import { revalidatePath } from 'next/cache';
import { redirect } from 'next/navigation';
import { createProduct } from '@/services/productService';

export async function createProductAction(formData: FormData) {
  const name = formData.get('name') as string;
  const price = Number(formData.get('price'));

  // 服务端验证
  if (!name || price <= 0) {
    return { error: '参数无效' };
  }

  await createProduct({ name, price });

  revalidatePath('/products'); // 让产品列表页缓存失效，重新获取
  redirect('/products');       // 或者重定向
}
```

```tsx
// 在 Client Component 中使用
'use client';
import { useFormState } from 'react-dom';
import { createProductAction } from './actions';

export function CreateProductForm() {
  const [state, formAction] = useFormState(createProductAction, null);

  return (
    <form action={formAction}>
      <input name="name" required />
      <input name="price" type="number" required />
      {state?.error && <p className="text-red-500">{state.error}</p>}
      <button type="submit">创建</button>
    </form>
  );
}
```

---

## 5. 并行数据加载

多个接口并行请求，避免瀑布：

```tsx
// ✅ 并行（快）
export default async function DashboardPage() {
  const [user, stats, products] = await Promise.all([
    getUser(),
    getStats(),
    getTopProducts(),
  ]);

  return <Dashboard user={user} stats={stats} products={products} />;
}

// ❌ 串行（慢，每个等前一个完成）
export default async function DashboardPage() {
  const user = await getUser();
  const stats = await getStats();      // 等 user 完成才开始
  const products = await getTopProducts(); // 等 stats 完成才开始
  // ...
}
```

---

## 常见陷阱

| 陷阱 | 后果 | 解决方案 |
|------|------|----------|
| 用户数据不设 `cache: 'no-store'` | 用户 A 的数据被全局缓存，用户 B 看到 | 强制不缓存 |
| Server Component 写 `useState` 管理服务端数据 | 编译错误 | 数据直接 `await` 获取，无需状态管理 |
| Client Component 里用 `async/await` 直接 fetch | React 不直接支持 Client 端 async 组件 | 改用 useQuery / SWR |
| 忘记给 QueryClient 加 Provider | React Query hooks 报错 | 在 app/providers.tsx 中配置 |
| Server Action 忘记 `'use server'` | 函数在客户端运行，安全漏洞 | 文件顶部加 `'use server'` |
