# Figma MCP 读稿工作流

## 概述

Figma MCP 将设计稿的节点结构、样式属性、组件数据传入 Claude 上下文。核心原则：**先提取 token，再编码**。直接从 Figma 数据写代码会导致样式值硬编码散落各处，维护成本极高。

## 第一阶段：提取设计 token

拿到 Figma 数据后，先系统性地提取以下内容：

### 1. 颜色变量

识别颜色的语义分层：

```
原始颜色（调色板）
├── 主色系：#FF6B35（品牌橙）、#FF8C5F、#FFA882
├── 中性色：#0A0A0A、#1A1A1A、#6B6B6B、#ABABAB、#F5F5F5、#FFFFFF
└── 语义色：success #10B981、error #EF4444、warning #F59E0B

语义映射
├── text-primary → #0A0A0A
├── text-secondary → #6B6B6B
├── bg-page → #FFFFFF
├── bg-surface → #F5F5F5
├── border-default → #E5E5E5
└── brand-primary → #FF6B35
```

**立即写成 CSS 变量或 Tailwind 配置，不要先"记住"颜色值：**

```css
/* styles/tokens.css */
:root {
  --color-brand: #FF6B35;
  --color-brand-light: #FF8C5F;
  --color-text-primary: #0A0A0A;
  --color-text-secondary: #6B6B6B;
  --color-bg-page: #FFFFFF;
  --color-bg-surface: #F5F5F5;
  --color-border: #E5E5E5;
}
```

### 2. 字体规格

从标题、正文、标签等文本节点提取规律：

| 用途 | 字体 | 字号 | 字重 | 行高 |
|------|------|------|------|------|
| 大标题 (H1) | Clash Display | 48px | 700 | 1.1 |
| 二级标题 (H2) | Clash Display | 32px | 600 | 1.2 |
| 正文 | Inter | 16px | 400 | 1.6 |
| 辅助文字 | Inter | 14px | 400 | 1.5 |
| 标签/按钮 | Inter | 14px | 500 | 1 |

**写成字体配置：**

```ts
// lib/fonts.ts
import { Inter } from 'next/font/google';
import localFont from 'next/font/local';

export const inter = Inter({
  subsets: ['latin'],
  variable: '--font-body',
});

export const clashDisplay = localFont({
  src: '../public/fonts/ClashDisplay-Variable.woff2',
  variable: '--font-display',
});
```

### 3. 间距规律

通常是 4px 的倍数（4、8、12、16、20、24、32、40、48、64）。记录项目使用的间距规律。

### 4. 其他 token

- **圆角**：`--radius-sm: 4px`、`--radius-md: 8px`、`--radius-lg: 16px`、`--radius-full: 9999px`
- **阴影**：`--shadow-card: 0 4px 24px rgba(0,0,0,0.08)`
- **动画时长**：`--duration-fast: 150ms`、`--duration-normal: 250ms`

## 第二阶段：组件层级分析

在 Figma 数据中识别：

1. **原子组件**：按钮、标签、输入框、图标——提取出来单独实现
2. **复合组件**：卡片、列表项、导航栏——由原子组件组合
3. **页面模板**：整体布局、网格系统、响应式断点

**记录组件清单：**
```
原子层：
  - Button（variant: primary/secondary/ghost, size: sm/md/lg）
  - Badge（variant: success/warning/error）
  - Avatar（size: sm/md/lg）

复合层：
  - ProductCard（含 image、title、price、badge）
  - NavBar（含 logo、links、CTA）
  - HeroSection（含 headline、subtext、cta、image）
```

## 第三阶段：实现顺序

1. **先建 token 文件**（`styles/tokens.css` 或 `tailwind.config.ts`）
2. **再建原子组件**（按钮、图标等）
3. **再建复合组件**（卡片、导航等）
4. **最后组装页面**

## Token 使用规范

```tsx
// ❌ 硬编码 —— 不要这样
<div style={{ color: '#0A0A0A', background: '#FF6B35' }}>

// ✅ 使用 CSS 变量
<div style={{ color: 'var(--color-text-primary)', background: 'var(--color-brand)' }}>

// ✅ 或者 Tailwind 自定义 token（需在 tailwind.config.ts 中配置）
<div className="text-text-primary bg-brand">
```

## 响应式断点提取

从 Figma 的 Frame 宽度识别断点设计：

| Frame 宽度 | 对应断点 | Next.js / Tailwind |
|------------|----------|-------------------|
| 375px | 手机 | `default` (mobile-first) |
| 768px | 平板 | `md:` |
| 1280px | 桌面 | `lg:` 或 `xl:` |

**H5 场景注意：** 如果只有手机设计稿，从 375px 开始，用 `max-width: 480px` 限制内容宽度，超出宽度居中展示。

## 常见 Figma MCP 数据示例

Figma MCP 通常返回类似以下结构：

```json
{
  "id": "123:456",
  "name": "ProductCard",
  "type": "FRAME",
  "backgroundColor": { "r": 1, "g": 1, "b": 1, "a": 1 },
  "children": [
    {
      "name": "product-image",
      "type": "RECTANGLE",
      "width": 320,
      "height": 240,
      "cornerRadius": 12
    },
    {
      "name": "product-title",
      "type": "TEXT",
      "characters": "商品名称",
      "style": {
        "fontFamily": "Inter",
        "fontWeight": 600,
        "fontSize": 18,
        "lineHeightPx": 27,
        "fills": [{ "color": { "r": 0.04, "g": 0.04, "b": 0.04 } }]
      }
    }
  ]
}
```

**颜色转换：** Figma 颜色是 0-1 的 RGB 值，需要 × 255 转为十六进制：
```ts
const toHex = (r: number, g: number, b: number) =>
  '#' + [r, g, b].map(v => Math.round(v * 255).toString(16).padStart(2, '0')).join('');
```
