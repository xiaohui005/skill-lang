# orval 配置与使用

## 概述

orval 是 Next.js C 端项目从 OpenAPI 规范生成 TypeScript 类型 + 请求函数（+ 可选 React Query hooks）的工具。与管理端的 `@umijs/openapi` 作用相同，共用同一份后端 `openapi.json`。

## 安装

```bash
npm install -D orval
```

## 基础配置

```ts
// orval.config.ts
import { defineConfig } from 'orval';

export default defineConfig({
  api: {
    input: {
      target: './docs/openapi.json', // 新规范：./docs/backend-api/{entry}-api.json；旧项目：./docs/openapi.json
    },
    output: {
      mode: 'tags-split',           // 按 tag 分文件（对应 Controller）
      target: './src/services',      // 生成到 src/services/
      schemas: './src/services/model', // 类型定义单独存放
      client: 'react-query',         // 生成 React Query hooks（C 端推荐）
      override: {
        mutator: {
          path: './src/lib/api-client.ts', // 自定义 fetch 封装
          name: 'apiClient',
        },
      },
    },
  },
});
```

## 自定义 fetch 封装

orval 生成的代码会调用你定义的 `apiClient` 函数，在这里统一处理认证 token 等：

```ts
// src/lib/api-client.ts
export const apiClient = async <T>({
  url,
  method,
  params,
  data,
  headers,
}: {
  url: string;
  method: 'GET' | 'POST' | 'PUT' | 'DELETE' | 'PATCH';
  params?: Record<string, unknown>;
  data?: unknown;
  headers?: Record<string, string>;
}): Promise<T> => {
  const baseUrl = process.env.NEXT_PUBLIC_API_URL || '';

  const queryString = params
    ? '?' + new URLSearchParams(params as Record<string, string>).toString()
    : '';

  const response = await fetch(`${baseUrl}${url}${queryString}`, {
    method,
    headers: {
      'Content-Type': 'application/json',
      ...getAuthHeaders(),    // 从 localStorage / cookie 取 token
      ...headers,
    },
    body: data ? JSON.stringify(data) : undefined,
  });

  if (!response.ok) {
    throw new Error(`API Error: ${response.status}`);
  }

  return response.json();
};

function getAuthHeaders(): Record<string, string> {
  // 浏览器环境（Client Component）
  if (typeof window !== 'undefined') {
    const token = localStorage.getItem('token');
    return token ? { Authorization: `Bearer ${token}` } : {};
  }
  // 服务器环境（Server Component）—— 需要从 cookies() 读取
  return {};
}
```

**Server Component 中的认证：** 在 Server Component 里调用 API，需要用 `cookies()` 读取 token：

```ts
// src/lib/server-api-client.ts（专用于 Server Components）
import { cookies } from 'next/headers';

export const serverApiClient = async <T>(options: ApiOptions): Promise<T> => {
  const cookieStore = cookies();
  const token = cookieStore.get('auth_token')?.value;

  const response = await fetch(`${process.env.API_URL}${options.url}`, {
    ...options,
    headers: {
      'Content-Type': 'application/json',
      ...(token ? { Authorization: `Bearer ${token}` } : {}),
    },
    cache: 'no-store', // 用户数据不缓存！
  });

  return response.json();
};
```

## 生成命令

```bash
# 生成一次
npx orval --config orval.config.ts

# 推荐加到 package.json scripts
{
  "scripts": {
    "generate:api": "orval --config orval.config.ts"
  }
}
```

## 生成后的使用方式

### React Query hooks（Client Component）

```tsx
// orval 生成的 hook（自动处理加载、错误、缓存）
'use client';
import { useGetProducts } from '@/services/productController';

export function ProductList() {
  const { data, isLoading, error } = useGetProducts({
    page: 1,
    pageSize: 20,
  });

  if (isLoading) return <Skeleton />;
  if (error) return <ErrorMessage />;

  return <Grid items={data?.list ?? []} />;
}
```

### 直接调用（Server Component）

```tsx
// Server Component 直接调用生成的函数
import { getProducts } from '@/services/productController';

export default async function ProductPage() {
  const data = await getProducts({ page: 1, pageSize: 20 });
  return <ProductGrid products={data.list} />;
}
```

### 类型使用

```tsx
// 使用生成的类型
import type { ProductInfo, CreateProductRequest } from '@/services/model';

const columns: ColumnDef<ProductInfo>[] = [
  { accessorKey: 'name', header: '商品名称' },
  { accessorKey: 'price', header: '价格' },
];
```

## 与 openapi.json 同步

- 后端接口更新后，重新运行 `npm run generate:api`
- 生成的文件（`src/services/`）提交到 git，方便 CI 检查类型变化
- 如果找不到 openapi.json 或不确定是否最新，询问用户确认

## 配置选项参考

| 配置项 | 说明 | 推荐值 |
|--------|------|--------|
| `client` | 生成的客户端类型 | `'react-query'`（C 端）、`'fetch'`（轻量） |
| `mode` | 文件组织方式 | `'tags-split'`（按 Controller 分文件） |
| `mock` | 是否生成 Mock | 开发时可开启 |
| `override.mutator` | 自定义 fetch 函数 | 需要配置认证时使用 |
