# Widget 编写规范

## const 使用规则

| 场景 | 是否 const | 示例 |
|---|---|---|
| 字面量 Widget | ✅ 必须 | `const Text('Hello')`, `const SizedBox(height: 16)` |
| 构造函数全 const 参数 | ✅ 必须 | `const Icon(Icons.home)` |
| 自定义 Widget 构造函数 | ✅ 声明 const | `const MyWidget({super.key})` |
| 含运行时变量 | ❌ 不可 | `Text(userName)` |
| 静态装饰对象 | ✅ 提取为类常量 | `static const _padding = EdgeInsets.all(16)` |

```dart
// ❌ 错误：每次 build 创建新对象
Widget build(BuildContext context) {
  return Padding(
    padding: EdgeInsets.all(16), // 每次都新建
    child: Text('Hello'),        // 缺少 const
  );
}

// ✅ 正确
class MyWidget extends StatelessWidget {
  static const _padding = EdgeInsets.all(16);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: _padding,
      child: const Text('Hello'),
    );
  }
}
```

## Widget 提取规则

| 信号 | 操作 |
|---|---|
| build 方法超过 80 行 | 提取子 Widget |
| 同一结构出现 2 次以上 | 提取为共享 Widget |
| 嵌套超过 5 层 | 提取中间层 |
| 有独立的交互逻辑 | 提取为独立 Widget（**非方法**）|

```dart
// ❌ 错误：用方法提取（无法独立重建）
Widget _buildHeader() { return Container(...); }

// ✅ 正确：用独立 Widget 提取（可独立重建，可 const）
class _Header extends StatelessWidget {
  const _Header({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) { return Container(...); }
}
```

## 构造函数规范

```dart
class UserCard extends StatelessWidget {
  const UserCard({        // ✅ 必须 const
    super.key,            // ✅ 必须 super.key
    required this.name,   // ✅ required 在前
    this.subtitle,        // ✅ 可选在后
    this.onTap,           // ✅ 回调最后
  });

  final String name;      // ✅ final 声明
  final String? subtitle; // ✅ 可选用 nullable
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) { ... }
}
```

## 列表性能规则

| 场景 | 方案 | 原因 |
|---|---|---|
| 长列表（>20 项）| `ListView.builder` | 懒加载，按需创建 |
| 网格 | `GridView.builder` | 同上 |
| 异构列表 | `CustomScrollView` + `SliverList` | 混合布局 |
| 列表项有唯一 ID | 添加 `ValueKey(item.id)` | 正确复用和动画 |
| 列表项不变 | 列表项 Widget 加 const | 避免重建 |

## 性能触发规范（汇总）

### Widget 构建触发

| 触发条件 | 必须动作 | 验收标准 |
|---|---|---|
| Widget 嵌套 > 5 层 | 提取子 Widget | 单 Widget build < 50 行 |
| build 方法 > 80 行 | 拆分为多个小 Widget | 单 build < 80 行 |
| 静态文本/图标未加 const | 添加 const | 所有字面量 Widget 加 const |

### 列表性能触发

| 触发条件 | 必须动作 | 验收标准 |
|---|---|---|
| 列表数据 > 20 条 | 使用 ListView.builder | 懒加载，滚动流畅 |
| 列表项高度固定 | 指定 itemExtent | 滚动性能提升 |
| 列表项需保持状态 | 使用 AutomaticKeepAliveClientMixin | Tab 切换不丢失状态 |

### 图片性能触发

| 触发条件 | 必须动作 | 验收标准 |
|---|---|---|
| 加载网络图片 | `CachedNetworkImage`（红线 #3）| 缓存 + placeholder + error |
| 图片显示尺寸 < 原图 | 指定 cacheWidth/cacheHeight | 内存占用降低 |
| 列表中大量图片 | 懒加载 + 缓存 + 指定尺寸 | 滚动不卡顿 |

### 动画性能触发

| 触发条件 | 必须动作 | 验收标准 |
|---|---|---|
| 自定义动画 | `AnimatedBuilder` + child 参数 | child 不随动画重建 |
| 动画区域频繁重绘 | 包裹 `RepaintBoundary` | 隔离重绘范围 |
| 动画帧率 < 60fps | 分析并优化（减少 build 范围）| 稳定 60fps |

### 状态管理性能触发

| 触发条件 | 必须动作 | 验收标准 |
|---|---|---|
| 顶层 setState 导致整树重建 | 使用 Riverpod 局部更新 | 只重建需要更新的 Widget |
| Provider 监听整对象但只用一字段 | 使用 `select` 精确监听 | 字段不变时不重建 |
| build 中使用 ref.read | 改为 `ref.watch` | UI 正确响应状态变化 |

### 内存触发

| 触发条件 | 必须动作 | 验收标准 |
|---|---|---|
| StatefulWidget 创建了 Controller/Stream | dispose 中释放 | 无内存泄漏 |
| 持有大对象引用 | dispose 中置 null | 页面退出后内存释放 |
| 异步回调中调用 setState | 检查 mounted | 不在已销毁 Widget 上 setState |

### 构建产物触发

| 触发条件 | 必须动作 |
|---|---|
| Release 构建 | 启用 `--obfuscate` + `--split-debug-info` |
| APK 体积 > 20MB | 启用 `--tree-shake-icons` + 检查资源 |
| 包含未使用的 assets | 清理 pubspec.yaml assets 声明 |

## 模板

参考：
- `templates/stateless_widget.dart` — StatelessWidget 模板
- `templates/stateful_widget.dart` — StatefulWidget 模板（含 dispose）
- `templates/page_template.dart` — 完整页面模板（ConsumerWidget + AsyncValue 三态）
