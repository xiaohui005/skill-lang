# Flutter 主题和样式

> **关联红线 #9**：深色模式 theme token 全部覆盖 → 不要硬编码 `Colors.white` / `Colors.black`。
> **Critical 上报触发**：theme token 删除 / 重命名（破坏所有引用）。

## ThemeData 配置

```dart
import 'package:flutter/material.dart';

class AppTheme {
  static ThemeData lightTheme = ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: Colors.blue,
      brightness: Brightness.light,
    ),
    primaryColor: Colors.blue,
    textTheme: const TextTheme(
      displayLarge: TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
      displayMedium: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
      titleLarge: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
      bodyLarge: TextStyle(fontSize: 16),
      bodyMedium: TextStyle(fontSize: 14),
    ),
    appBarTheme: const AppBarTheme(
      elevation: 0,
      centerTitle: true,
    ),
    cardTheme: CardTheme(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );

  static ThemeData darkTheme = ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: Colors.blue,
      brightness: Brightness.dark,
    ),
    brightness: Brightness.dark,
  );
}
```

## 应用主题（`themeMode: ThemeMode.system` 跟随系统）

```dart
MaterialApp(
  theme: AppTheme.lightTheme,
  darkTheme: AppTheme.darkTheme,
  themeMode: ThemeMode.system,
  home: const HomePage(),
);
```

## 访问主题

```dart
final theme = Theme.of(context);
final colorScheme = theme.colorScheme;
final textTheme = theme.textTheme;

Container(
  color: colorScheme.primary,
  child: Text('Hello', style: textTheme.headlineMedium),
);
```

## 颜色管理（颜色常量）

```dart
class AppColors {
  static const primary = Color(0xFF2196F3);
  static const secondary = Color(0xFF03DAC6);
  static const success = Color(0xFF4CAF50);
  static const warning = Color(0xFFFFC107);
  static const error = Color(0xFFF44336);

  static const background = Color(0xFFF5F5F5);
  static const surface = Color(0xFFFFFFFF);
  static const text = Color(0xFF212121);
  static const textSecondary = Color(0xFF757575);
  static const divider = Color(0xFFBDBDBD);
}
```

> 深色模式下不要直接用 `AppColors.surface`，应用 `Theme.of(context).colorScheme.surface`，让 ThemeData 自动切换。

## 文本样式

```dart
class AppTextStyles {
  static const h1 = TextStyle(fontSize: 32, fontWeight: FontWeight.bold, height: 1.2);
  static const h2 = TextStyle(fontSize: 28, fontWeight: FontWeight.bold, height: 1.2);
  static const body = TextStyle(fontSize: 16, height: 1.5);
  static const caption = TextStyle(fontSize: 12, color: AppColors.textSecondary);
}
```

## 间距和尺寸

```dart
class AppSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;
  static const xxl = 48.0;
}

class AppSizes {
  static const iconSm = 16.0;
  static const iconMd = 24.0;
  static const iconLg = 32.0;
  static const buttonHeight = 48.0;
  static const inputHeight = 56.0;
}
```

## 响应式设计

```dart
class ScreenUtil {
  static double width(BuildContext context) => MediaQuery.of(context).size.width;

  static bool isMobile(BuildContext context) => width(context) < 600;
  static bool isTablet(BuildContext context) => width(context) >= 600 && width(context) < 1024;
  static bool isDesktop(BuildContext context) => width(context) >= 1024;
}
```

或用 `LayoutBuilder`：

```dart
LayoutBuilder(
  builder: (context, constraints) {
    if (constraints.maxWidth < 600) return MobileLayout();
    return DesktopLayout();
  },
)
```

## 自定义字体

`pubspec.yaml`：
```yaml
flutter:
  fonts:
    - family: Roboto
      fonts:
        - asset: assets/fonts/Roboto-Regular.ttf
        - asset: assets/fonts/Roboto-Bold.ttf
          weight: 700
```

`ThemeData(fontFamily: 'Roboto', ...)`。

## 暗黑模式

```dart
final brightness = Theme.of(context).brightness;
final isDark = brightness == Brightness.dark;
```

切换主题应通过 Riverpod `StateProvider<ThemeMode>` 而非 ChangeNotifier（红线 #1）。

## 最佳实践

1. **统一主题**：在 ThemeData 中定义全局样式
2. **颜色常量**：用常量管理颜色 + 优先用 `Theme.of(context).colorScheme`，避免硬编码
3. **响应式设计**：适配不同屏幕尺寸
4. **暗黑模式**：必须支持明暗两种主题（红线 #9）
5. **文本样式**：定义统一的文本样式系统
