# Flutter 键盘弹起处理（红线 #10 配套）

## 红线条款

**含 TextField 的页面必须 `resizeToAvoidBottomInset` + Scrollable + 小屏测试** → iPhone SE 等小屏键盘弹起时输入框不被遮挡。

## 必备三件套

### 1. Scaffold 默认行为

```dart
Scaffold(
  resizeToAvoidBottomInset: true,  // ← 默认就是 true，但建议显式声明
  body: ...,
)
```

设为 `false` 仅限于背景图全屏 / 自定义键盘行为场景，且必须有备用方案。

### 2. 内容必须 Scrollable

包 `SingleChildScrollView` / `ListView` / `CustomScrollView`，确保键盘弹起时内容可滚到输入框处：

```dart
Scaffold(
  body: SingleChildScrollView(
    padding: EdgeInsets.only(
      bottom: MediaQuery.of(context).viewInsets.bottom + 16,
    ),
    child: Column(
      children: [
        TextField(...),
        TextField(...),
        ElevatedButton(onPressed: ..., child: Text('提交')),
      ],
    ),
  ),
)
```

### 3. 小屏真机测试

最容易遮挡的机型：iPhone SE (3rd gen) / iPhone 11（短屏）。tasks.md device_matrix 必须包含其中一台 + 真机测过键盘弹起。

## 常见错误

### 1. `resizeToAvoidBottomInset: false` 加上不可滚动 Column

```dart
// ❌ 错误：键盘遮挡底部按钮，无法点击
Scaffold(
  resizeToAvoidBottomInset: false,
  body: Column(
    children: [TextField(...), Spacer(), ElevatedButton(...)],
  ),
)
```

### 2. Scrollable 但 padding 不含 viewInsets

```dart
// ❌ 错误：键盘弹起后底部内容被遮挡（滚不到底）
SingleChildScrollView(
  padding: EdgeInsets.all(16),  // 没考虑键盘高度
  child: ...,
)

// ✅ 正确：动态 padding 含键盘高度
SingleChildScrollView(
  padding: EdgeInsets.only(
    left: 16,
    right: 16,
    top: 16,
    bottom: MediaQuery.of(context).viewInsets.bottom + 16,
  ),
  child: ...,
)
```

### 3. iOS 键盘 Safe Area 处理

```dart
// 在 modal bottom sheet 中正确处理键盘
showModalBottomSheet(
  isScrollControlled: true,  // ← 关键：允许 sheet 高度跟随键盘
  builder: (context) => Padding(
    padding: EdgeInsets.only(
      bottom: MediaQuery.of(context).viewInsets.bottom,
    ),
    child: TextField(...),
  ),
);
```

## 反方视角键盘四问（review.md 第 3) 项之一）

```
□ 键盘弹起遮挡输入框？（resizeToAvoidBottomInset + Scrollable + 小屏验证）
```

## 常用 Dismiss 键盘模式

```dart
// 点击空白区域收起键盘
GestureDetector(
  onTap: () => FocusScope.of(context).unfocus(),
  child: Scaffold(...),
)

// 滑动列表时收起键盘
ListView(
  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
  children: [...],
)
```
