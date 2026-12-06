# Flutter 状态管理（Riverpod 详细约定）

## 关联红线

- 红线 #1：状态管理必须 Riverpod（局部 UI 状态可用 setState）
- 红线 #4：State 类必须 freezed
- 红线 #11：AsyncValue 三态强制 + error 态有 retry button

## Provider 类型决策

| 场景 | Provider 类型 | 说明 |
|---|---|---|
| 异步数据获取 | `FutureProvider` / `FutureProvider.family` | 配合 `AsyncValue.when(loading:, error:, data:)` 处理三态（红线 #11）|
| 实时数据流 | `StreamProvider` | 同上 |
| 复杂业务状态 | `StateNotifierProvider` | 购物车、表单、多步骤流程 |
| 简单开关状态 | `StateProvider` | 主题、语言 |

**当你想用 ChangeNotifier 时**：停下来。用 `StateNotifierProvider` 代替（红线 #1）。

## Provider 命名规范

| Provider 类型 | 命名模式 | 示例 |
|---|---|---|
| 数据获取 | `{entity}Provider` | `userProvider`, `productListProvider` |
| 带参数 | `{entity}ByIdProvider` | `userByIdProvider` |
| 状态管理 | `{entity}NotifierProvider` | `cartNotifierProvider` |
| 过滤/派生 | `filtered{Entity}Provider` | `filteredProductsProvider` |
| 配置/服务 | `{service}Provider` | `apiClientProvider`, `configProvider` |

## Provider 组织方式

```
lib/features/{feature}/
├── providers/
│   ├── {feature}_provider.dart      # FutureProvider / StreamProvider
│   ├── {feature}_notifier.dart      # StateNotifier + Provider
│   └── {feature}_state.dart         # freezed State 类
```

规则：
- 每个 feature 目录下独立 `providers/` 文件夹
- State 类必须用 freezed，禁止手写 copyWith
- 一个文件只导出一个 Provider（复杂场景可例外）
- 跨 feature 的 Provider 放 `core/providers/`

## ref.watch vs ref.read 决策

| 场景 | 用法 | 原因 |
|---|---|---|
| build 方法中 | `ref.watch` | 状态变化时自动重建 |
| 事件回调中 | `ref.read` | 只需当前值，不监听 |
| initState / dispose | `ref.read` | 生命周期方法不应监听 |
| 异步操作中 | `ref.read` | 避免闭包捕获过期 ref |

```dart
// ❌ 错误：build 中用 read，UI 不会更新
Widget build(BuildContext context, WidgetRef ref) {
  final user = ref.read(userProvider); // 不会响应变化
  return Text(user.name);
}

// ✅ 正确
Widget build(BuildContext context, WidgetRef ref) {
  final user = ref.watch(userProvider); // 自动重建
  return Text(user.name);
}
```

## autoDispose 使用规则

| 场景 | 是否 autoDispose | 原因 |
|---|---|---|
| 页面级数据 | ✅ 是 | 离开页面释放资源 |
| 搜索/筛选 | ✅ 是 | 避免内存泄漏 |
| 全局配置 | ❌ 否 | 应用生命周期内常驻 |
| 认证状态 | ❌ 否 | 全局共享 |
| 购物车 | ❌ 否 | 跨页面保持 |

## AsyncValue 三态强制（红线 #11）

```dart
// ✅ 正确：穷举处理
userAsync.when(
  loading: () => const LoadingView(),
  error: (e, st) => ErrorView(error: e, onRetry: () => ref.invalidate(userProvider)),
  data: (user) => UserProfile(user: user),
);

// ❌ 错误：只处理 data，忽略 loading/error
if (userAsync.value != null) UserProfile(user: userAsync.value!)
```

> error 态必须有 retry button，不能只显示 "出错了" 文案。empty 态需独立判定（data 为空集合时）。

## 常见错误

### 1. Provider 内部修改状态而非替换

```dart
// ❌ 错误：直接修改 list
class CartNotifier extends StateNotifier<List<Item>> {
  void add(Item item) {
    state.add(item); // 不会触发重建！
  }
}

// ✅ 正确：创建新 list
class CartNotifier extends StateNotifier<List<Item>> {
  void add(Item item) {
    state = [...state, item];
  }
}
```

### 2. FutureProvider 中忘记处理取消

```dart
// ✅ 正确：支持取消
final searchProvider = FutureProvider.autoDispose.family<List<Product>, String>(
  (ref, query) async {
    final cancelToken = CancelToken();
    ref.onDispose(() => cancelToken.cancel());
    return await api.search(query, cancelToken: cancelToken);
  },
);
```

### 3. 循环依赖

```dart
// ❌ 错误：A watch B，B watch A → 死循环
// ✅ 正确：提取共享依赖
final sharedProvider = Provider((ref) => computeShared());
final aProvider = Provider((ref) => computeA(ref.watch(sharedProvider)));
final bProvider = Provider((ref) => computeB(ref.watch(sharedProvider)));
```

### 4. 在 Provider 中使用 BuildContext

```dart
// ❌ 错误：Provider 不应依赖 BuildContext
// ✅ 正确：通过 ref 传递依赖
final brightnessProvider = StateProvider<Brightness>((ref) => Brightness.light);
```

### 5. 顶层 setState 导致整树重建

```dart
// ❌ 错误：顶层 _AppState 调 setState
// ✅ 正确：用 Riverpod 局部更新
final cartProvider = StateProvider<int>((ref) => 0);

class CartButton extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(cartProvider); // 只有这个 Widget 重建
    return Badge(label: Text('$count'), child: Icon(Icons.shopping_cart));
  }
}
```

### 6. .select 精确监听

```dart
// ❌ 错误：监听整个对象但只用一个字段
final user = ref.watch(userProvider);
return Text(user.name);   // user 任意字段变化都重建

// ✅ 正确：select 精确监听
final name = ref.watch(userProvider.select((u) => u.name));
return Text(name);  // 只有 name 变化才重建
```

## Riverpod 测试

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

void main() {
  test('cart notifier add item', () {
    final container = ProviderContainer(
      overrides: [
        // 可 override Provider
      ],
    );
    addTearDown(container.dispose);

    container.read(cartNotifierProvider.notifier).add(Item('apple'));
    expect(container.read(cartNotifierProvider).items.length, 1);
  });
}
```

更多依赖注入解耦原则见 `../common/architecture-principles.md`。

## 模板

参考 `templates/riverpod_provider.dart` 完整模板（含 FutureProvider / StateNotifierProvider / freezed State）。
