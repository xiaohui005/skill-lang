# Flutter 项目骨架

新建 Flutter 项目（Riverpod + go_router + freezed + Dio + CachedNetworkImage + Hive）的初始化指引。

## 创建项目

```bash
flutter create --org com.example --project-name myapp \
  --platforms=ios,android \
  --description "My Flutter App" \
  myapp
cd myapp
```

## 推荐目录结构

```
lib/
├── main.dart
├── app/                      # 应用配置
│   ├── routes.dart           # go_router 路由表
│   ├── theme.dart            # theme token（colors / textStyles / spacing）
│   └── locale.dart           # i18n 配置
├── features/                 # 按业务拆分
│   └── [feature]/
│       ├── presentation/     # pages/ + widgets/ + controllers/
│       │   ├── pages/
│       │   └── widgets/
│       ├── domain/           # entities/ + repositories/(接口)
│       └── data/             # models/ + datasources/ + repositories/(实现)
├── core/                     # 跨业务基础设施
│   ├── constants/
│   ├── errors/
│   ├── network/              # Dio + 拦截器
│   ├── storage/              # Hive + SharedPreferences 封装
│   └── utils/                # formatters / validators
├── l10n/                     # app_zh.arb + app_en.arb
└── shared/widgets/           # 跨 feature 共享组件
```

## pubspec.yaml 核心依赖

```yaml
name: myapp
environment:
  sdk: ">=3.2.0 <4.0.0"
  flutter: ">=3.16.0"

dependencies:
  flutter:
    sdk: flutter
  flutter_localizations:
    sdk: flutter

  # 状态管理（红线 #1）
  flutter_riverpod: ^2.4.0

  # 路由（红线 #2）
  go_router: ^13.0.0

  # 网络
  dio: ^5.4.0

  # 网络图片（红线 #3）
  cached_network_image: ^3.3.0

  # 数据类（红线 #4）
  freezed_annotation: ^2.4.0
  json_annotation: ^4.8.0

  # 离线缓存
  hive: ^2.2.0
  hive_flutter: ^1.1.0
  shared_preferences: ^2.2.0

  # 工具
  intl: any
  permission_handler: ^11.0.0
  logger: ^2.0.0

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^3.0.0

  # 代码生成
  build_runner: ^2.4.0
  freezed: ^2.4.0
  json_serializable: ^6.7.0

flutter:
  uses-material-design: true
  generate: true
```

## l10n.yaml

```yaml
arb-dir: lib/l10n
template-arb-file: app_en.arb
output-localization-file: app_localizations.dart
```

`lib/l10n/app_en.arb` + `app_zh.arb` 同 key。

## main.dart

```dart
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'app/router.dart';
import 'app/theme.dart';
import 'l10n/app_localizations.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'My App',
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('zh'), Locale('en')],
      routerConfig: router,
    );
  }
}
```

## analysis_options.yaml

```yaml
include: package:flutter_lints/flutter.yaml

linter:
  rules:
    prefer_const_constructors: true
    prefer_const_literals_to_create_immutables: true
    avoid_print: true
    use_super_parameters: true
```

## 平台配置

### Android (`android/app/build.gradle`)

```gradle
android {
  compileSdkVersion 34
  defaultConfig {
    applicationId "com.example.myapp"
    minSdkVersion 21    // 变更需 Critical 上报
    targetSdkVersion 34
  }
}
```

### iOS (`ios/Runner/Info.plist`)

```xml
<key>MinimumOSVersion</key>
<string>12.0</string>      <!-- 变更需 Critical 上报 -->
```

## 编码生成

任何 freezed / json_serializable 改动后：

```bash
dart run build_runner build --delete-conflicting-outputs
```

## 第一个 feature 模板

参考：
- `templates/page_template.dart` — 完整页面模板（ConsumerWidget + AsyncValue 三态）
- `templates/riverpod_provider.dart` — Provider 模板
- `templates/stateful_widget.dart` / `stateless_widget.dart` — Widget 模板
