# SEO 规范

## 必须实现的基础 SEO

### 根 layout.tsx

每个 Next.js 项目必须在根 `layout.tsx` 中设置基础 metadata：

```tsx
// app/layout.tsx
import { Metadata } from 'next';

export const metadata: Metadata = {
  metadataBase: new URL('https://example.com'), // 必须：用于生成 OG 图片的完整 URL
  title: {
    default: '网站名称',         // 没有子页面 title 时的默认值
    template: '%s | 网站名称',   // 子页面 title 的模板（%s 替换为子页面 title）
  },
  description: '网站描述，100-160 个字符，会出现在搜索结果摘要中',
  keywords: ['关键词1', '关键词2', '关键词3'],
  openGraph: {
    type: 'website',
    locale: 'zh_CN',
    siteName: '网站名称',
  },
  robots: {
    index: true,
    follow: true,
  },
};
```

### 动态页面的 generateMetadata

每个需要 SEO 的动态页面：

```tsx
// app/products/[id]/page.tsx
import { Metadata } from 'next';
import { getProduct } from '@/services/productService';

interface Props {
  params: { id: string };
}

export async function generateMetadata({ params }: Props): Promise<Metadata> {
  const product = await getProduct(params.id);

  if (!product) {
    return { title: '商品不存在' };
  }

  return {
    title: product.name,                  // 会套用 layout 的 template：'商品名 | 网站名称'
    description: product.description?.slice(0, 160),
    openGraph: {
      title: product.name,
      description: product.description,
      images: [
        {
          url: product.coverImage,
          width: 1200,
          height: 630,
          alt: product.name,
        },
      ],
      type: 'website',
    },
    // 商品页通常不需要 canonical（URL 本身就是规范链接）
  };
}
```

### 列表页的静态 metadata

```tsx
// app/products/page.tsx
export const metadata: Metadata = {
  title: '全部商品',
  description: '浏览我们的商品列表，找到你喜欢的...',
  openGraph: {
    title: '全部商品 | 网站名称',
    description: '...',
  },
};
```

---

## OG 图片

**方式一：静态图片**（简单场景）

```tsx
openGraph: {
  images: [{ url: '/og-default.jpg', width: 1200, height: 630 }],
},
```

**方式二：动态生成 OG 图片**（Next.js `opengraph-image.tsx`）

```tsx
// app/products/[id]/opengraph-image.tsx
import { ImageResponse } from 'next/og';
import { getProduct } from '@/services/productService';

export const size = { width: 1200, height: 630 };
export const contentType = 'image/png';

export default async function OGImage({ params }: { params: { id: string } }) {
  const product = await getProduct(params.id);

  return new ImageResponse(
    (
      <div
        style={{
          background: '#0A0A0A',
          width: '100%',
          height: '100%',
          display: 'flex',
          flexDirection: 'column',
          alignItems: 'center',
          justifyContent: 'center',
          padding: '48px',
        }}
      >
        <h1 style={{ color: 'white', fontSize: 60, fontWeight: 700 }}>
          {product.name}
        </h1>
        <p style={{ color: '#ABABAB', fontSize: 28 }}>
          ¥{product.price}
        </p>
      </div>
    ),
    { ...size }
  );
}
```

---

## 结构化数据（JSON-LD）

帮助搜索引擎理解页面内容类型，获取富摘要展示（星级评分、价格等）：

```tsx
// components/ProductJsonLd.tsx
export function ProductJsonLd({ product }: { product: Product }) {
  const jsonLd = {
    '@context': 'https://schema.org',
    '@type': 'Product',
    name: product.name,
    description: product.description,
    image: product.images,
    offers: {
      '@type': 'Offer',
      price: product.price,
      priceCurrency: 'CNY',
      availability: product.inStock
        ? 'https://schema.org/InStock'
        : 'https://schema.org/OutOfStock',
    },
    aggregateRating: product.rating
      ? {
          '@type': 'AggregateRating',
          ratingValue: product.rating.average,
          reviewCount: product.rating.count,
        }
      : undefined,
  };

  return (
    <script
      type="application/ld+json"
      dangerouslySetInnerHTML={{ __html: JSON.stringify(jsonLd) }}
    />
  );
}
```

**常用 Schema 类型：**
- `Product` — 商品页
- `Article` — 文章/博客
- `Organization` — 公司/机构
- `BreadcrumbList` — 面包屑导航
- `FAQPage` — FAQ 页面
- `LocalBusiness` — 本地商户

---

## Sitemap

```tsx
// app/sitemap.ts
import { MetadataRoute } from 'next';
import { getAllProducts } from '@/services/productService';

export default async function sitemap(): Promise<MetadataRoute.Sitemap> {
  const products = await getAllProducts();

  const productUrls = products.map((product) => ({
    url: `https://example.com/products/${product.id}`,
    lastModified: product.updatedAt,
    changeFrequency: 'weekly' as const,
    priority: 0.8,
  }));

  return [
    {
      url: 'https://example.com',
      lastModified: new Date(),
      changeFrequency: 'daily',
      priority: 1,
    },
    {
      url: 'https://example.com/products',
      lastModified: new Date(),
      changeFrequency: 'daily',
      priority: 0.9,
    },
    ...productUrls,
  ];
}
```

---

## Robots.txt

```tsx
// app/robots.ts
import { MetadataRoute } from 'next';

export default function robots(): MetadataRoute.Robots {
  return {
    rules: [
      {
        userAgent: '*',
        allow: '/',
        disallow: ['/api/', '/admin/', '/user/'],
      },
    ],
    sitemap: 'https://example.com/sitemap.xml',
  };
}
```

---

## SEO 检查清单

公开页面上线前确认：

- [ ] `generateMetadata` 已实现（title、description）
- [ ] OpenGraph 标签已设置（title、description、image）
- [ ] OG 图片尺寸为 1200×630px
- [ ] `metadataBase` 在根 layout 中已设置
- [ ] 关键页面有对应的结构化数据
- [ ] `sitemap.ts` 包含了这个页面
- [ ] `robots.ts` 没有误封 allow 路径
- [ ] 页面有 `<h1>` 标签（每页一个）
- [ ] 图片有 `alt` 属性

## 不需要 SEO 的页面（无需 generateMetadata）

- 登录页、注册页（登录状态下才有意义）
- 个人中心（用户专属内容）
- 订单详情（私密内容）
- 购物车（临时状态）
