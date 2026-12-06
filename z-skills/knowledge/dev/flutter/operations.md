# Flutter 操作步骤

## 项目根预读（30 秒，编码前必做）

```bash
cat pubspec.yaml                                   # Flutter / Dart 版本约束 + dependencies
cat pubspec.lock | head -30                        # 实际锁定版本（与 yaml 声明可能不一致）
cat lib/app/theme.dart 2>/dev/null \
  || ls lib/core/theme/ 2>/dev/null                # theme token
cat lib/app/routes.dart 2>/dev/null \
  || cat lib/app/router.dart 2>/dev/null           # go_router 路由表
ls lib/features/                                   # 已有功能模块
cat analysis_options.yaml                          # lint 规则
cat l10n.yaml 2>/dev/null && ls lib/l10n/          # i18n 配置
grep "minSdkVersion" android/app/build.gradle      # 决定低端兼容性
grep "MinimumOSVersion" ios/Runner/Info.plist      # iOS 最低版本
```

避免错把 Material 3 项目当 Material 2 推导样式 / 错把已有 widget 重写。然后再读用户需求。

## 复述确认（硬关卡，三段必齐）

1. **环境结构复述**：Flutter / Dart 版本 + 关键依赖版本 + minSdkVersion + iOS 最低版本 + theme 模式（M2/M3）+ 路由模式
2. **变更核心复述**：用自己的话复述目标 + 关键约束（≤ 150 字），明确"产出物 = X，不在范围 = Y"
3. **机型矩阵复述**：本次 PR 计划测哪些机型？哪些是真机？哪些是模拟器？

模糊回应（"差不多"、"你看着办"）必须追问到明确肯定。

### 性能 / 调试类问题强制追问三件事

当用户的需求是性能 / 卡顿 / jank / 帧率 / 调试 / Bug 排查类，**必须**先追问到：

| 必问字段 | 不能跳过的原因 |
|---|---|
| **具体机型** | iPhone 14 Pro vs Redmi 9 上根因可能完全不同（GPU vs CPU vs 内存）|
| **OS 版本** | iOS 17 vs iOS 16 / Android 13 vs Android 11 系统行为差异显著 |
| **复现场景** | "首屏加载慢" / "某列表滑动 jank" / "退到后台再回来卡" — 路径不同决定排查方向 |

不允许用"我看代码自己分析"代替。

### 术语歧义锚定

| 术语 | 用户口语可能指 | Flutter 默认含义 |
|---|---|---|
| "Widget" | 完整页面 / 一个组件 / 局部 UI 块 | 任何 build 返回 Widget 的可复用单元 |
| "页面" | 整页 Scaffold / 半屏 modal / 路由页 | 注册到 go_router 的路由页 |
| "状态" | UI 状态 / 业务状态 / 持久化状态 | 业务状态走 Riverpod；UI 局部状态走 setState；持久化走 Hive/SharedPreferences |
| "主题" | 整体配色 / 单页样式 / theme token | theme token 全局，单页可 override |
| "小改动" | 改一个文字 / 加一个按钮 / 调整间距 | **AI 不允许自判**（红线 #6），用户必须明文 `--lite` |
| "适配" | 屏幕尺寸 / 平台差异 / 机型 / 无障碍 | 默认指**机型矩阵 + 平台差异**双维度，必须复述确认指哪一种 |

## 资产扫描（A 层硬关卡）


如未支持 `--type flutter`，回退手动扫描：

```bash
find lib -name "*.dart" | xargs grep -l "extends StatelessWidget\|extends StatefulWidget\|extends ConsumerWidget"
grep -rn "Provider<\|StateNotifierProvider\|FutureProvider\|StreamProvider" lib/
find lib -name "theme*.dart"
find lib -name "router*.dart" -o -name "routes*.dart"
find lib/l10n -name "*.arb"
cat pubspec.yaml | grep -A 1 "dependencies:"
```

JSON 输出含：`widgets_existing[]` / `providers_existing[]` / `theme_tokens[]` / `routes_existing[]` / `l10n_keys[]` / `dependencies`。

读完输出**已查清单 markdown 表格**：

**scanned_at**：`<ISO time>`

| 类别 | 名称 | 类型/复用决策 | reasoning |
|---|---|---|---|
| relevant_widgets | ProductCard | will_extend | 本次商品详情页复用此 Card 改 props |
| providers_to_reuse | userProvider | FutureProvider&lt;User&gt; | 已有用户拉取 |
| theme_tokens_used | AppColors.primary | use | 保持配色一致 |

## 规划提案

为每个新页面 / 新 Widget 输出 markdown 规划提案。包含 8 段：

1. **顶部摘要表**（候选 ≥ 2 必须用 markdown 表格，推荐项加粗）
2. **候选详情**（折叠区，含 reasoning ≥ 50 字）
3. **state_management 子选择**（嵌套候选用二级表格）
4. **device_matrix**（顶部表 + 折叠详情，关键字段 minimum_set_satisfied / emulator_only_acceptable）
5. **platform_differences**（表格，adr_required 列）
6. **i18n_a11y_check**（4 字段表格：locales_required / rtl_test / dynamic_font_size_test / screen_reader_test）
7. **abstraction_decisions**（表格：pattern / occurrences / decision / target / reasoning）
8. **user_choice**（null 时禁止编码，必须追问到具体 candidate id）

**硬关卡**：
- `user_choice: null` → 禁止进入 tasks.md
- 用户口头模糊回应（"都行" / "随便" / "按推荐项做" / "你定" / "看着办"）等价于 null
- candidates ≥ 2 + reasoning ≥ 50 字
- `device_matrix` 必填（红线 #7），`minimum_set_satisfied` 必须为 true
- `platform_differences[].adr_required: true` 时 tasks.md 必须含 ADR 段（红线 #8）
- `i18n_a11y_check` 四字段必填（红线 #9）
- 抽象决策不能全部 `no_abstract_yet`（≥ 3 occurrences 必抽，跨 dev-* 共性红线）
- 禁止把候选 approach + reasoning 全嵌套在 JSON 块里


## tasks.md 编写

按 `templates/page_template.dart` 等模板填充。tasks.md 必含段：

- 页面 / 路由 / 设计输入 / 状态管理 / Widget 拆分 / 设计 token
- **device_matrix**（红线 #7 必填，含 ios / android / tested_results）
- **ADR-XX**（红线 #8 — 仅当有 platform_differences[].adr_required: true 时）
- **i18n_a11y_checklist**（红线 #9 — 6 项 checkbox，编码完成后逐项勾选）

完整模板示例见 SKILL.md 第三步章节内 + `templates/`。

## 编码：团队选型清单（不可协商）

| 领域 | 选型 | 禁止替代 |
|---|---|---|
| 状态管理 | **Riverpod**（局部 UI 状态可用 setState）| provider 包 / ChangeNotifier 业务状态（红线 #1）|
| 路由 | **go_router** | 手写 Navigator.push（红线 #2）|
| 网络请求 | **Dio** + 拦截器 | 直接用 http 包 |
| 图片加载 | **CachedNetworkImage** | Image.network（红线 #3）|
| 数据类 | **freezed** + json_serializable | 手写 toJson/fromJson（红线 #4）|
| 离线缓存 | **Hive**（结构化）或 SharedPreferences（KV）| - |
| 代码生成 | `dart run build_runner build --delete-conflicting-outputs` | 手写 .g.dart / .freezed.dart |

## 性能约束（编码时随手核对）

| 触发条件 | 必须动作 |
|---|---|
| 加载网络图片 | `CachedNetworkImage` + placeholder + errorWidget（红线 #3）|
| 列表 > 20 条 | `ListView.builder`（非 `ListView + children`）|
| Widget 嵌套 > 5 层 | 提取子 Widget，单 build < 50 行 |
| 自定义动画 | `AnimatedBuilder` + child 参数（child 不随动画重建）|
| 文件 > 300 行 | 拆分 |

详细触发规范见 `widget-basics.md` + `state-management.md`。

## 禁止清单

| 禁止 | 原因 | 替代 |
|---|---|---|
| `dynamic` 类型 | 类型不安全 | 明确声明类型（JSON 反序列化场景 `Map<String, dynamic>` 例外）|
| `print()` | 生产泄露 | `logger` 包 |
| 硬编码字符串 | 不可维护 + i18n 违规（红线 #9）| 提取到 constants 或 l10n |
| `BuildContext` 异步传递 | context 失效 | `mounted` 检查或 ref |
| `Image.network` | 无缓存（红线 #3）| `CachedNetworkImage` |
| 手写 `Navigator.push` | 不可维护（红线 #2）| `go_router` |
| `Colors.white` / `Colors.black` 硬编码 | 不支持深色模式（红线 #9）| theme token |

## 构建 / 验证

```bash
flutter pub get                                      # 拉依赖
dart run build_runner build --delete-conflicting-outputs  # 代码生成（freezed / g.dart）
flutter analyze                                      # 静态分析
flutter test                                         # 单元测试
flutter build apk --debug                            # Android debug
flutter build ios --debug --no-codesign              # iOS debug
flutter run -d <device-id>                           # 真机运行
```

机型矩阵真机测试 — 在 tasks.md 的 device_matrix 上每台真机跑一次，填 `tested_results`。
