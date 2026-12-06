# C 端设计原则

> 本文件翻译并整合自 Anthropic frontend-design skill，适配 Next.js C 端开发场景。

## 核心哲学

设计有辨识度的界面，而不是"现代简洁的 UI"。在写代码前，确定一个**明确的视觉方向**并坚定执行。刻意的极简和刻意的繁复都是好设计——没有立场才是坏设计。

## 开始前的四个问题

1. **目的**：这个页面解决什么问题？谁在用？（购物、阅读、互动、注册？）
2. **调性**：选一个具体方向——极致简约、厚重工业感、柔和有机、编辑杂志风、复古未来主义、奢华精致、童趣玩具感、原始粗犷……**选一个极端，不要选"介于两者之间"。**
3. **记忆点**：用户看完会记住什么？明确一个核心视觉锚。
4. **限制**：性能预算（C 端 LCP < 2.5s）、可访问性、框架版本。

## 五个执行维度

### 1. 字体

选有个性的字体，用 `next/font` 加载（避免外部请求 + CLS）。

**配对策略：** 展示字体（大标题）+ 正文字体（阅读内容）

```ts
// 好的字体配对示例
import { Playfair_Display, DM_Sans } from 'next/font/google';
// 展示：Playfair Display（优雅衬线）+ 正文：DM Sans（现代无衬线）

import { Space_Grotesk, Lora } from 'next/font/google';
// 展示：Lora（文学感衬线）+ 正文：Space Grotesk（几何感）

import localFont from 'next/font/local';
// 用项目自己的字体文件，存放于 public/fonts/
```

**禁止使用的字体（太通用，没辨识度）：**
- Arial、Helvetica
- Inter（作为 display 字体时）
- Roboto
- system-ui / -apple-system

**字体尺度要有节奏感：** 不要从 14px 到 16px 到 18px 线性递增——用更戏剧性的对比，如 14px → 24px → 48px。

### 2. 配色

用 CSS 变量定义调色板，确保一致性。

**有效配色结构：**
```
主色（品牌色）：1-2 个，有强烈个性
辅助色（支撑）：1-2 个，烘托主色
中性色（背景/文字）：3-5 个灰度
语义色（状态）：success、error、warning
```

**好的配色来自对比，不来自均衡：**
- 深色背景 + 亮色强调 → 强对比戏剧感
- 低饱和主色 + 高饱和强调色 → 克制中的惊喜
- 单色调（monochromatic）+ 一个互补强调色 → 高级感

**禁止的"AI 感"配色：**
- `#667eea → #764ba2`（过度使用的紫蓝渐变）
- 白色背景 + `#6366F1` 按钮 + `#8B5CF6` 强调（Tailwind 默认紫色系）
- 所有颜色饱和度相同、权重相同

### 3. 动效

动效要聚焦高价值时刻，不要散乱。

**React 中推荐 Motion 库（`motion/react`）：**

```tsx
// 页面加载入场——staggered reveal（最有价值的动效）
import { motion } from 'motion/react';

export function ProductGrid({ products }) {
  return (
    <div>
      {products.map((product, i) => (
        <motion.div
          key={product.id}
          initial={{ opacity: 0, y: 24 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ delay: i * 0.08, duration: 0.4, ease: 'easeOut' }}
        >
          <ProductCard product={product} />
        </motion.div>
      ))}
    </div>
  );
}
```

**有价值的动效时刻：**
- 页面/列表初次加载的入场（staggered reveal）
- 主要 CTA 按钮的 hover 状态
- 模态框、抽屉的出现/消失
- 页面切换过渡

**避免的动效：**
- 所有元素都加 hover 动效（视觉噪音）
- 纯装饰性的无限循环动画（分散注意力）
- 动效时长超过 500ms（让用户等待）

### 4. 布局构图

打破预期，制造视觉张力。

**可以尝试的构图策略：**
- **非对称**：左右不等分，打破网格的"平衡感"
- **叠加**：元素相互重叠（`position: relative` + 负 margin）
- **突破容器**：某些元素延伸到容器外（标题文字从容器左侧溢出）
- **对角线流向**：用倾斜的分隔线、旋转的装饰元素引导视线
- **大留白**：大量空间包围少量内容，制造呼吸感
- **密集排版**：信息密集，杂志版式感

**Hero Section 不要用的**：图片居左、文字居右、蓝色 CTA 按钮。这是最"AI 感"的布局。

### 5. 背景与质感

不要用纯色背景。用质感创造氛围：

```css
/* 噪点纹理（细腻的颗粒感） */
.bg-grain {
  background-image: url("data:image/svg+xml,..."); /* SVG 噪点 */
  /* 或用 CSS filter */
}

/* 渐变网格 */
.bg-gradient-mesh {
  background:
    radial-gradient(circle at 20% 50%, rgba(255, 107, 53, 0.15) 0%, transparent 50%),
    radial-gradient(circle at 80% 20%, rgba(59, 130, 246, 0.1) 0%, transparent 40%),
    #0A0A0A;
}

/* 几何图案 */
.bg-grid {
  background-image: linear-gradient(rgba(255,255,255,.05) 1px, transparent 1px),
                    linear-gradient(90deg, rgba(255,255,255,.05) 1px, transparent 1px);
  background-size: 64px 64px;
}
```

**对应 Next.js：** 这些背景效果放在 CSS 变量中，通过全局 `globals.css` 或组件 CSS Module 使用。

## 方向参考词库

当用户没有给出视觉方向时，根据场景选择：

| 产品类型 | 可参考方向 |
|----------|------------|
| 电商/商城 | 杂志编辑感、极简奢华、活力街头 |
| SaaS 工具 | 精密工业感、数据美学、沉浸黑暗 |
| 内容/媒体 | 优质印刷感、报纸排版、学术严肃 |
| 社区/社交 | 温暖有机感、童趣玩具、手绘质感 |
| 医疗/健康 | 柔和自然、临床干净、信任蓝白 |
| 金融/科技 | 未来科技感、冷峻几何、信息密集 |

## 实现配套清单

确定视觉方向后，在开始编码前完成：

- [ ] CSS 变量文件（颜色、字体、间距）写好
- [ ] `next/font` 字体加载配置完成
- [ ] 主要颜色对比度符合 WCAG AA（4.5:1）
- [ ] 核心动效方案确定（入场动效用什么）
- [ ] 响应式断点策略明确（mobile-first？）
