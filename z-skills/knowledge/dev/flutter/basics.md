# Flutter 项目基础

## 工具链版本

- **Flutter**: 3.16+
- **Dart**: 3.2+
- **Android**: minSdkVersion 21（按项目调整，但变更需 Critical 上报）
- **iOS**: MinimumOSVersion 12.0+（按项目调整，但变更需 Critical 上报）

## 项目结构（团队约束）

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
│       ├── domain/           # entities/ + repositories/(接口)
│       └── data/             # models/ + datasources/ + repositories/(实现)
├── core/                     # constants/ + errors/ + network/ + storage/
│                             # + utils/（含 formatters / validators）
├── l10n/                     # app_zh.arb + app_en.arb（生成 .dart）
└── shared/widgets/           # 跨 feature 共享组件
```

## 团队选型清单（不可协商）

| 领域 | 选型 | 替代方案禁用 | 关联红线 |
|---|---|---|---|
| 状态管理 | **Riverpod**（局部 UI 状态可用 setState）| provider 包 / ChangeNotifier 业务状态 | #1 |
| 路由 | **go_router** | 手写 `Navigator.push` | #2 |
| 网络请求 | **Dio** + 拦截器 | 直接用 http 包 | - |
| 图片加载 | **CachedNetworkImage** | `Image.network` | #3 |
| 数据类 | **freezed** + json_serializable | 手写 toJson/fromJson | #4 |
| 离线缓存 | **Hive**（结构化）或 SharedPreferences（KV）| - | - |
| 代码生成 | `dart run build_runner build --delete-conflicting-outputs` | 手写 `.g.dart` / `.freezed.dart` | - |

> **为什么这些选型很重要**：测试表明，没有明确约束时 AI 会用 `Image.network` 代替 `CachedNetworkImage`（声明依赖但不实际使用），用 `provider + ChangeNotifier` 代替 Riverpod。这些"偷懒"在代码审查中一定会被打回。

## 常用命令

```bash
flutter pub get                                              # 拉依赖
dart run build_runner build --delete-conflicting-outputs     # 代码生成（freezed / json_serializable）
flutter analyze                                              # 静态分析
flutter test                                                 # 单元测试
flutter test --coverage                                      # 覆盖率
flutter run -d <device-id>                                   # 真机/模拟器运行
flutter build apk --release --obfuscate --split-debug-info=build/symbols   # Android release（混淆）
flutter build ios --release --obfuscate --split-debug-info=build/symbols   # iOS release
flutter doctor -v                                            # 环境检查
dart fix --apply                                             # 自动修复 lint
```

## 学习资源

- [Flutter 官方文档](https://docs.flutter.dev/)
- [Flutter 主题文档](https://docs.flutter.dev/cookbook/design/themes)
- [Material Design 3](https://m3.material.io/)
- [Platform Channels](https://docs.flutter.dev/platform-integration/platform-channels)
- [插件开发](https://docs.flutter.dev/packages-and-plugins/developing-packages)
- Riverpod / go_router / freezed 各自官方文档
