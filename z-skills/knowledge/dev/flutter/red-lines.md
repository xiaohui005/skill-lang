# Flutter 编码红线

## 红线表（🔴 硬约束 / 🟡 决策建议 / 🟢 模式参考）

| # | 规则 | 强度 | 违反后果 | 适用场景 |
|---|---|---|---|---|
| 1 | 状态管理必须 Riverpod（局部 UI 状态可用 setState）| 🔴 | 禁止 provider 包 + ChangeNotifier 管理业务状态；review 必打回 | 任何业务状态管理代码 |
| 2 | 路由必须 go_router | 🔴 | 禁止手写 `Navigator.push`；review 必打回 | 任何路由跳转代码 |
| 3 | 网络图片必须 CachedNetworkImage | 🔴 | 禁止 `Image.network`（无缓存、无 placeholder）| 任何加载网络图片代码 |
| 4 | 数据类必须 freezed + json_serializable | 🔴 | 禁止手写 toJson/fromJson；所有 State/Model/Entity 类必须用 freezed | 任何数据类定义 |
| 5 | tasks.md 不写「关键设计决策」/「设计决策」/「实施决策」章节 | 🔴（v3 流程）| lint L9（error 级）阻止 commit | 编写 tasks.md 时 |
| 6 | 不允许 AI 自主判定为「小改动」绕流程 — Lite 模式只接受用户**明文声明** `--lite` | 🔴（v3 流程）| 流程纪律破坏 | 任何"改动量评估"时 |
| 7 | **PR 必须声明 device_matrix**（≥ 1 iOS 含低端 + ≥ 1 Android 含低端）| 🔴（Flutter 灵魂）| tasks.md execution-contract-reviewer 拒绝；CI 阻断 | 任何 PR / tasks.md 编写时 |
| 8 | **iOS-Android 行为不一致时必须写 ADR** — 不能只写 `if (Platform.isIOS)` 不解释 | 🔴（Flutter 灵魂）| platform_differences[].adr_required: true 时 tasks.md 必须含 ADR 段 | 涉及平台差异代码时 |
| 9 | **动态字号 200% / screen reader / 至少英中 locale / RTL 必须测过** | 🔴（Flutter 灵魂）| 任一项缺失视为无障碍 i18n 违规 | 涉及 UI 文本 / 图标 / 输入时 |
| 10 | **含 TextField 的页面必须 `resizeToAvoidBottomInset` + Scrollable + 小屏测试** | 🔴 | iPhone SE 等小屏键盘弹起时输入框被遮挡 → 用户无法输入 | 涉及 TextField 时 |
| 11 | **数据驱动 widget 必须 loading / error（含 retry button）/ empty 三态** | 🔴 | AsyncValue.when 三态强制；error 态必须有 retry button + offline 提示 | 任何 FutureProvider / StreamProvider 消费 widget |

## 详细说明

### 红线 #1：状态管理必须 Riverpod

反例：
```dart
// ❌ provider 包 + ChangeNotifier 管理业务状态
class CartModel extends ChangeNotifier { ... }
ChangeNotifierProvider(create: (_) => CartModel(), child: ...)
```

正例：
```dart
// ✅ Riverpod StateNotifierProvider
final cartNotifierProvider = StateNotifierProvider<CartNotifier, CartState>(
  (ref) => CartNotifier(),
);
```

例外：单页面纯 UI 局部状态（折叠展开 / 输入框焦点）可用 setState。业务状态（购物车 / 用户 / 表单提交）必须 Riverpod。

### 红线 #7：device_matrix 强制最小集

| 平台 | 最小集 | 不达标处理 |
|---|---|---|
| iOS | ≥ 1 台，**至少 1 台是低端** | 仅给"我的 iPhone 14 Pro"不够，必须补 iPhone SE / 较旧机型 |
| Android | ≥ 1 台，**至少 1 台是低端** | 仅给"我的 Pixel 7"不够，必须补千元机 / 5 年前机型（如 Redmi 9 / Galaxy A 系列）|
| 真机 vs 模拟器 | production 必须真机；非 production 可声明 `emulator_only_acceptable: true` 但需用户明确确认 |

不允许"我们用户都是高端机"绕过 — 实测低端 Android 占大盘 30-50% 的应用不在少数。详见 `device-matrix.md`。

### 红线 #11：AsyncValue 三态强制 + error retry button

```dart
// ✅ 正确：三态穷举 + error 态有 retry
userAsync.when(
  loading: () => const LoadingView(),
  error: (e, st) => ErrorView(error: e, onRetry: () => ref.invalidate(userProvider)),
  data: (user) => UserProfile(user: user),
);

// ❌ 错误：忽略 loading/error
if (userAsync.value != null) UserProfile(user: userAsync.value!)

// ❌ 错误：error 态无 retry
error: (e, st) => Text('出错了'),
```

> error 态必须有 retry button，不能只显示 "出错了" 文案。empty 态需独立判定（data 为空集合时）。

## 与流程关系

- **z-spec**：red-lines + patterns + device-matrix 驱动选型决策
- **z-execute**：编码时实时核对每条红线；user_choice / device_matrix / ADR / i18n_a11y 任一未满足 → 禁止编码
- **dev-review**：red-lines.md + review.md 反方视角 Flutter 四问 = code-reviewer 主框架
- **Critical 上报**：触发 minSdkVersion / iOS 最低版本 / theme token 删除 / 路由命名空间 / 引入 native plugin 任一项 = Critical → 上报用户
