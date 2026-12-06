# React-Web 操作步骤

execute 编码时按本文件路径加载 + 顺序执行。

## 一、操作步骤总览

```
1. 定位并读取架构文档
2. 澄清疑问（含实现建议）
2.5. 资产扫描 + 字段映射对齐 + 组件规划提案
3. 编写 tasks.md（脚手架复制填充）
4. execution-contract-reviewer 子代理
5. 人工确认（硬关卡）
6. 设计决策 + 渲染策略 + 生成 services（硬关卡）
7. 编码
8. code-reviewer 子代理
9. tester 子代理
```

详细场景路由见 `index.md`。本文件聚焦命令模板与操作步骤。

## 二、第二·五步：A 层资产扫描


输出 JSON 含：
- `components[]`：项目自定义组件（含 H5 / 商城 / 落地页专属如 Header / Footer / 分享按钮 / 拉新）
- `dicts[]`：现有字典 / 枚举定义
- `hooks[]`：现有 hooks
- `services_apis[]`：现有 API 调用包装

读完输出 **已查清单 markdown 表格**：

```markdown
**scanned_at**：<ISO time>

| 类别 | 名称 | 复用决策 | reasoning |
|---|---|---|---|
| relevant_components | ShareButton | will_reuse=true | 本次商品页分享复用现有组件 |
| render_strategy_existing_examples | `src/app/products/page.tsx` (ISR revalidate=60) | reference | 类似页面参考 |
| dicts_to_reference | OrderStatusEnum (`src/services/dict.ts`) | reference | — |
```

**硬规则**：reviewer 子代理会 grep 验证 `will_reuse: true` 的组件真实存在。

## 三、第二·五步：B 层规划提案


### 3.1 渲染策略候选

| 候选 | strategy | 推荐 |
|---|---|---|
| A | SSG + revalidate=300 | ✅ |
| B | SSR (force-dynamic) |  |

<details>
<summary>渲染策略详情</summary>

- **A**: SSG + revalidate=300 — 商品信息变更频率低，SSG 可秒级首屏（≥ 50 字）
- **B**: SSR (force-dynamic) — 需实时库存 / 个性化推荐时（≥ 50 字）

</details>

### 3.2 组件候选

| 候选 | 一句话核心 | 推荐 |
|---|---|---|
| A | 复用 `<ProductCard>` + 新增 `<ProductDetailGallery>` | ✅ |
| B | 完全自定义 `<ProductDetailLayout>` |  |

### 3.3 字段映射

| field | type | values | source |
|---|---|---|---|
| status | enum | 0=已下架 / 1=在售 / 2=预售 | src/services/dict.ts ProductStatus 已存在 |

### 3.4 抽象决策

详见 `patterns.md`。

### 3.5 user_choice 硬关卡

```
render_strategy_choice: null
components_choice: null
```

**禁止**进入第三步直到用户为每个 page 明确选两次（render strategy + components）。多 page 时支持"全 A/A"一字默认。

## 四、第三步：编写 tasks.md

按 `../../../skills/z-spec/assets/spec-template.md` 填充，输出到 `spec.md §7 任务拆解`（日期和任务名沿用架构 spec）。

页面类（SSG/SSR/ISR）填写示例：

```
页面：商品详情页
路由：/products/[id]
渲染策略：SSG + ISR（revalidate: 60）— 商品数据更新不频繁，需要 SEO
设计输入：Figma 设计稿 / 自行设计
数据源：ProductController.getProduct（Server Component async/await）
SEO：generateMetadata（title=商品名, description=商品描述, OG image=封面图）
Server/Client 拆分：
  - Server：页面布局、商品信息、SEO metadata
  - Client：加购按钮（useState）、图片轮播（交互）、评价加载更多（SWR）
```

CSR 页面类（登录后内容）：

```
页面：个人中心
路由：/account
渲染策略：CSR — 用户私有数据，无 SEO 需求
数据源：UserController.getProfile（SWR useQuery）
组件：'use client' 页面，SWR 获取用户数据
交互：编辑资料（Server Action）、头像上传
```

营销/静态页面类：

```
页面：营销落地页
路由：/campaign/summer-2026
渲染策略：SSG — 纯静态内容，无动态数据
设计输入：自行设计（调性：活力夏日、明亮配色）
SEO：generateMetadata + JSON-LD 结构化数据
```

## 五、第六步：渲染策略 + 生成 services 命令

### 5.1 定位 openapi.json

1. 扫描 `docs/backend-api/` 目录，查找 `*-api.json` 文件（新规范）
2. 如未找到，回退扫描 `docs/` 目录查找 `openapi.json` 或 `swagger.json`（旧项目）
3. 找不到 → 必须询问用户，不得猜测路径

### 5.2 生成 services

```bash
npx orval --config orval.config.ts
```

验证生成成功：
- 命令退出码为 0
- `src/services/` 目录下存在对应 `.ts` 文件
- 文件中包含本次任务相关的函数和类型定义

> 完整 orval 安装与配置见 `orval-setup.md`

## 六、第七步：编码场景路由

按 tasks.md 阶段顺序执行。每完成一个子任务立即勾选 checkbox。遇到阻塞 → 记录到 tasks.md「阻塞项」表，不强行推进。

| 编码内容 | 查阅 |
|---------|------|
| 渲染策略实现（SSG/SSR/ISR/CSR） | `rendering-strategy.md` |
| Server vs Client 组件拆分 | `server-components.md` |
| 数据获取（fetch/SWR/Server Actions） | `data-fetching.md` |
| Figma 设计稿实现 | `figma-mcp-workflow.md` |
| 自行设计视觉方向 | `design-principles.md` |
| SEO（Metadata/OG/JSON-LD） | `seo.md` |
| 性能优化（next/image/font/动态导入） | `performance.md` |
| orval 生成配置 | `orval-setup.md` |
| 以上无对应指南 | 搜索互联网 / context7 |

## 七、编码决策规则

| 编码场景 | 默认动作 |
|---------|---------|
| 实现 Server Component | 默认所有组件为 Server Component。直接 async/await 获取数据，不用 useState/useEffect |
| 需要交互 | 只把需要状态/事件/浏览器 API 的最小部分拆为 Client Component，保持页面主体在服务端 |
| 导入 API 函数 | 从 orval 生成的 services 导入，不手写 fetch（红线 #2）|
| 处理图片 | 一律用 `<Image>` from `next/image`，首屏图片加 `priority`（红线 #4）|
| 加载字体 | 一律用 `next/font`，不用 CSS `@import` |
| 实现公开页面 | 必须有 `generateMetadata`，根 `layout.tsx` 必须有 `metadataBase` + `title.template` |
| 访问响应数据 | 参照现有 fetch 封装确认数据路径 |

## 八、第八/九步：reviewer 与 tester

- 第八步：每完成一个完整功能块，对照 `review.md` 与 `../../../skills/z-execute/SKILL.md` `§ 收口审查` 执行独立审查
  - Major / Minor 问题 → 直接修复，重新 review
  - Critical 问题（渲染策略冲突 / SEO 遗漏 / 服务端密钥泄露）→ 上报用户确认后修复
- 第九步：全部任务完成后执行构建、类型检查与端到端页面验证
  - PASS → 完成
  - FAIL → 修复后重跑
  - PARTIAL PASS → 告知用户缺失项，由用户决定是否修复后重跑

测试通过后提醒用户："所有页面已完成并通过测试。如果全部前后端工作均已完成，建议使用 dev-architect 归档分支更新 ARCHITECTURE.md。"

## 九、产出规范

| 产出物 | 路径 | 说明 |
|--------|------|------|
| 编码产出 | 前端项目 `src/app/` + `src/components/` 各目录 | 页面、组件、Server Actions |
