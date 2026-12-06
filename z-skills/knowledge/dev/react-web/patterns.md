# React-Web 抽象模式

每个新页面规划阶段必须填抽象决策表，code-reviewer 子代理 grep 验证 `occurrences_in_codebase` 真实性。

## 一、抽象决策三元组

| 决策类型 | 含义 | 触发条件 | 目标位置举例 |
|---------|------|---------|-------------|
| `reuse_existing` | 复用现有 src/components/ / src/hooks/ / src/utils/ / src/services/dict.ts | A 层资产扫描已识别同款组件 / 字段 / 工具 | `src/components/ShareButton` / `src/services/dict.ts ProductStatus` |
| `abstract_new` | 抽新公共组件 / hook / utility / dict | grep 当前提交 occurrences ≥ 3 | `src/utils/price.ts formatPrice()` / `src/hooks/useProduct.ts` |
| `no_abstract_yet` | 当前不抽（YAGNI 但留 TODO 标记 + 触发条件）| occurrences < 3 或未来不确定 | TODO 注释 + 触发抽离的 occurrences 数（如"≥ 5 时抽"）|

## 二、典型 occurrences 触发阈值

| 模式 | 阈值 | 决策方向 |
|------|------|---------|
| 商品价格千分位格式化（人民币 / 多币种）| ≥ 3 处复制粘贴 | abstract_new → `src/utils/price.ts` |
| 分享按钮（微信 / QQ / 链接复制）| ≥ 2 处使用 | reuse_existing → `src/components/ShareButton` |
| `useEffect(fetchXxxDetail)` 同样模式 | ≥ 3 页面同样获取逻辑 | abstract_new → `src/hooks/useXxx.ts` |
| 列表页骨架屏 / 空状态 / 错误态 | ≥ 3 列表共用 | abstract_new → `src/components/ListStates/` |
| 图片懒加载封装 | 任何场景 | reuse_existing → `next/image`（红线 #4，禁止自封装）|
| API 请求函数封装 | 任何场景 | reuse_existing → orval 生成 `src/services/{tag}/`（红线 #2）|
| 字段类型定义 | 任何场景 | reuse_existing → `API.XxxItem`（红线 #5）|

## 三、B 层规划提案的「抽象决策」必填字段

每个 page / 组件输出 markdown 规划提案时必须包含：

```markdown
**抽象决策**：

| pattern | occurrences | decision | target | reasoning |
|---|---|---|---|---|
| 商品价格格式化（人民币千分位 + 分转元）| 5 | abstract_new | src/utils/price.ts formatPrice() | 5 处复制粘贴，应抽 utility |
| 分享按钮 | 4 | reuse_existing | src/components/ShareButton | 现有组件覆盖 |
```

**硬关卡**（reviewer 子代理验证）：
- `occurrences_in_codebase` 必须 grep 验证（不是凭空估计）
- `decision: abstract_new` 但代码中 target 文件未新建 → Critical
- `decision: no_abstract_yet` 但 occurrences ≥ 5 → 质疑决策合理性
- `decision: reuse_existing` 但 grep 发现实际未 import 该组件 → 视为「敷衍违规」（命中率 < 80%）

## 四、A 层资产扫描的复用决策表

资产扫描产出的「已查清单」按以下格式驱动复用：

| 类别 | 名称 | 复用决策 | reasoning |
|------|------|---------|-----------|
| relevant_components | ShareButton | will_reuse=true | 本次商品页分享复用现有组件 |
| render_strategy_existing_examples | `src/app/products/page.tsx` (ISR revalidate=60) | reference | 类似页面参考 |
| dicts_to_reference | OrderStatusEnum (`src/services/dict.ts`) | reference | — |
| hooks_existing | `useProduct.ts` | will_reuse=false / refactor | 当前实现仅满足旧接口；新需求需扩展 |
| services_apis | `getProduct(id)` | will_reuse=true | orval 已生成，直接 import |

**硬规则**：reviewer 子代理会 grep 验证 `will_reuse: true` 的组件真实存在并实际被 import。

## 五、render_strategy_choice 决策模式（Web 特异）

不同于 dev-frontend-admin 的 component-selection 决策（基于组件层级），dev-frontend-web 的核心决策是**渲染策略选择**。

每个新页面的 B 层规划提案必须含**渲染策略候选表**：

| 候选 | strategy | 推荐 |
|---|---|---|
| A | SSG + revalidate=300 | ✅ |
| B | SSR (force-dynamic) |  |

**约束**：
- candidates ≥ 2 候选
- 每个候选 reasoning ≥ 50 字（说明数据更新频率 / SEO 需求 / 用户私有性）
- `render_strategy_choice: null` 时**禁止**进入第三步编码
- 多 page 时支持「全 A/A」一字默认

完整决策树见 `rendering-strategy.md`。

## 六、抽象层次分层

| 层 | 例子 | 抽象时机 |
|---|------|---------|
| L1 utility（纯函数）| `formatPrice` / `parseDate` / `escapeHtml` | ≥ 3 occurrences 立刻抽 |
| L2 hook（带状态/副作用）| `useProduct` / `useDebounce` / `useInfiniteScroll` | ≥ 3 同样模式 + 跨页面复用 |
| L3 组件（纯展示）| `ProductCard` / `ShareButton` / `EmptyState` | ≥ 2 同样视觉 + 跨页面 |
| L4 复合组件 / 页面模板 | `ProductDetailLayout` | ≥ 2 同类页面（如 PC + 移动端版本）|

**反模式**：跨 L 层"打包"抽象（如把 `useProduct` + `ProductCard` + `formatPrice` 塞一个文件）—— 各 L 层独立文件，方便单测与替换。
