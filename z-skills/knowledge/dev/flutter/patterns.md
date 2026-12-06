# Flutter 抽象模式

## abstraction_decisions 通用规则

规划提案 B 层 `abstraction_decisions` 段必填。判定阈值：

| occurrences | decision |
|---|---|
| ≥ 3 处复制粘贴 | `abstract_new`（必抽 — 跨 dev-* 共性红线）|
| 已有相似抽象 ≥ 70% | `reuse_existing`（will_extend 改 props）|
| < 3 occurrences 且无现成抽象 | `no_abstract_yet`（暂不抽，记录复用候选）|

**规划提案不能全部 `no_abstract_yet`**（共性红线）。

## Riverpod Provider 类型决策

| 场景 | Provider 类型 | 说明 |
|---|---|---|
| 异步数据获取 | `FutureProvider` / `FutureProvider.family` | 配合 `AsyncValue.when` 处理三态（红线 #11）|
| 实时数据流 | `StreamProvider` | 同上 |
| 复杂业务状态 | `StateNotifierProvider` | 购物车、表单、多步骤流程 |
| 简单开关状态 | `StateProvider` | 主题、语言 |

**当你想用 ChangeNotifier 时**：停下来。用 `StateNotifierProvider` 代替。ChangeNotifier 不是本团队的选型（红线 #1）。

## Widget 提取模式

| 信号 | 操作 |
|---|---|
| build 方法超过 80 行 | 提取子 Widget |
| 同一结构出现 2 次以上 | 提取为共享 Widget（→ `lib/shared/widgets/`）|
| 嵌套超过 5 层 | 提取中间层 |
| 有独立的交互逻辑 | 提取为独立 Widget（**非方法**）|

```dart
// ❌ 错误：用方法提取（无法独立重建、无法 const）
Widget _buildHeader() { return Container(...); }

// ✅ 正确：用独立 Widget 提取（可独立重建、可 const）
class _Header extends StatelessWidget {
  const _Header({required this.title});
  final String title;
  @override
  Widget build(BuildContext context) { return Container(...); }
}
```

## 平台分流模式

| 场景 | 模式 | 何时升级到 ADR |
|---|---|---|
| 一行代码差异（如 `Platform.isIOS ? color1 : color2`）| 内联 if | 不需 ADR |
| 几行 UI 差异 | 抽 `PlatformXxx` Widget（如 `PlatformButton`）| 不需 ADR，但需一致性测试 |
| 行为根本不同（返回手势 / 权限请求 / 状态栏）| 各自走原生（CupertinoPageRoute / MaterialPageRoute）| **必须 ADR**（红线 #8）|
| 引入 native plugin / Platform Channel | 跨语言代码 | **Critical 上报** + ADR |

详见 `platform-differences.md`。

## 跨 feature 复用决策

| 内容 | 位置 |
|---|---|
| 仅本 feature 用 | `lib/features/{feature}/presentation/widgets/` |
| 跨 feature 复用 | `lib/shared/widgets/` |
| 业务无关纯工具 | `lib/core/utils/`（如 `formatters.dart` / `validators.dart`）|
| 业务无关纯组件（按钮 / 输入框）| `lib/shared/widgets/` |
| 跨 feature 的 Provider | `lib/core/providers/` |

## 文件结构抽象

```
lib/
├── main.dart
├── app/                      # 应用配置
│   ├── routes.dart           # go_router 路由表
│   ├── theme.dart            # theme token
│   └── locale.dart           # i18n 配置
├── features/                 # 按业务拆分
│   └── [feature]/
│       ├── presentation/     # pages/ + widgets/ + controllers/
│       ├── domain/           # entities/ + repositories/(接口)
│       └── data/             # models/ + datasources/ + repositories/(实现)
├── core/                     # constants/ + errors/ + network/ + storage/
│                             # + utils/（含 formatters / validators）
├── l10n/                     # app_zh.arb + app_en.arb（生成 .dart）
└── shared/widgets/           # 跨 feature 共享组件
```

## occurrences 实例（参考）

| pattern | occurrences | decision | target |
|---|---|---|---|
| 商品价格格式化（人民币千分位 + 分转元）| 5 | abstract_new | `lib/core/utils/price_formatter.dart` `formatPrice()` |
| 网络图片加载（CachedNetworkImage + placeholder + errorWidget）| 12 | abstract_new | `lib/shared/widgets/app_network_image.dart` |
| FutureProvider + AsyncValue.when 三态壳 | 8 | abstract_new | `lib/shared/widgets/async_value_view.dart` |
| Loading + Error + Empty 三态空模板 | 6 | abstract_new | `lib/shared/widgets/three_state_view.dart` |
