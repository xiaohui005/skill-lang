# Flutter 平台差异 + ADR（红线 #8 配套）

## 灵魂解释

iOS-Android 行为不一致时**必须写 ADR** — 不能只在代码里写 `if (Platform.isIOS)` 不解释。`platform_differences[].adr_required: true` 时 tasks.md 必须含 ADR 段。

## 何时需要 ADR

| 场景 | 是否需要 ADR | 处理方式 |
|---|---|---|
| 一行代码差异（如 `Platform.isIOS ? color1 : color2`）| ❌ 不需要 | 内联 if |
| 几行 UI 差异 | ❌ 不需要 | 抽 `PlatformXxx` Widget |
| **行为根本不同**（返回手势 / 权限请求 / 状态栏）| ✅ **必须 ADR** | 各自走原生（CupertinoPageRoute / MaterialPageRoute）|
| **引入 native plugin / Platform Channel** | ✅ **ADR + Critical 上报** | 跨语言代码 |

## ADR 模板

ADR（Architecture Decision Record）属 spec 决策性质，按 
- **关联 spec**：写入 `docs/dev-spec/spec/{spec_folder}/spec.md` §3 决策与权衡段（单一事实源；ADR 即 §3 的一个条目）
- **长 ADR 独立附件**（≥ 50 行 / 多个 ADR）：`docs/dev-spec/spec/{spec_folder}/alternatives.md` 或 `attachments/adr-XX.md`，spec.md §3 简要引用

模板（写入位置见上）：

```markdown
## ADR-01: 返回手势 iOS-Android 差异

- **现象**：iOS 期望左滑返回，Android 期望物理返回键
- **根因**：用户预期不同（iOS 左滑是系统级手势，Android 物理返回是 OS 约定）
- **决策**：iOS 用 CupertinoPageRoute（启用左滑返回），Android 默认 MaterialPageRoute + BackHandler
- **代价**：双端代码分叉，但符合用户预期
- **替代方案**：统一用滑动返回 → Android 用户困惑率高 → 拒绝
```

## 反方视角平台差异四问

```
□ iOS 和 Android 行为是否一致？（BackHandler / 滑动返回 / 状态栏 / 键盘）
□ iOS-only 库（Cupertino）有 Material 对应吗？反之亦然？
□ Permissions API 的 iOS-Android 差异处理？（相机权限请求时机不同）
□ 字体 / 图标 / 间距在两个平台上是否一致？
```

## 检测平台

```dart
import 'dart:io';
import 'package:flutter/foundation.dart';

Widget build(BuildContext context) {
  if (kIsWeb) {
    return WebWidget();
  } else if (Platform.isIOS) {
    return IOSWidget();
  } else if (Platform.isAndroid) {
    return AndroidWidget();
  } else {
    return DefaultWidget();
  }
}
```

## 平台特定 UI 模式

```dart
class PlatformButton extends StatelessWidget {
  final VoidCallback onPressed;
  final String text;
  const PlatformButton({super.key, required this.onPressed, required this.text});

  @override
  Widget build(BuildContext context) {
    if (Platform.isIOS) {
      return CupertinoButton(onPressed: onPressed, child: Text(text));
    } else {
      return ElevatedButton(onPressed: onPressed, child: Text(text));
    }
  }
}
```

## 权限管理（permission_handler）

```dart
import 'package:permission_handler/permission_handler.dart';

class PermissionService {
  Future<bool> requestCameraPermission() async {
    final status = await Permission.camera.request();
    return status.isGranted;
  }
}
```

**Android 配置（AndroidManifest.xml）**：
```xml
<manifest>
    <uses-permission android:name="android.permission.CAMERA" />
    <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
</manifest>
```

**iOS 配置（Info.plist）**：
```xml
<key>NSCameraUsageDescription</key>
<string>需要访问相机以拍照</string>
<key>NSLocationWhenInUseUsageDescription</key>
<string>需要访问位置信息</string>
```

## Platform Channels（MethodChannel / EventChannel）

引入 native plugin 或 Platform Channel = **Critical**，必须上报用户确认。简要范式：

**Flutter 端 MethodChannel**：
```dart
class BatteryService {
  static const platform = MethodChannel('com.example.app/battery');

  Future<int> getBatteryLevel() async {
    try {
      final int result = await platform.invokeMethod('getBatteryLevel');
      return result;
    } on PlatformException catch (e) {
      return -1;
    }
  }
}
```

**Android (Kotlin)**：在 `MainActivity.configureFlutterEngine` 中注册 `MethodChannel.setMethodCallHandler`。
**iOS (Swift)**：在 `AppDelegate.application` 中注册 `FlutterMethodChannel.setMethodCallHandler`。

EventChannel 用于事件流（传感器 / 电池电量推送），范式类似但用 `setStreamHandler`。

> 本文件已整合平台通道（MethodChannel / EventChannel / Pigeon）与双端适配核心范式。

## 平台特定配置

**Android (`android/app/build.gradle`)**：`compileSdkVersion` / `minSdkVersion` / `targetSdkVersion` / `signingConfig` / ProGuard。
**iOS (`ios/Runner/Info.plist`)**：`CFBundleDisplayName` / `CFBundleVersion` / `MinimumOSVersion` / 权限描述字符串。

变更 minSdkVersion / iOS 最低版本 = **Critical**，必须上报用户。

## 最佳实践

1. **统一接口**：使用抽象类定义平台接口
2. **错误处理**：捕获 `PlatformException`
3. **权限管理**：使用 `permission_handler` 统一管理
4. **平台检测**：使用 `Platform.isXXX` 或 `kIsWeb`
5. **原生代码**：保持简洁，复杂逻辑放在 Dart 层
