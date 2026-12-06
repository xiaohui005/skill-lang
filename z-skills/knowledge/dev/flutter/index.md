# Flutter 知识库

## 介绍

本知识库面向 Flutter 3.16+ / Dart 3.2+ 跨平台移动应用开发，覆盖团队选型（Riverpod / go_router / freezed / Dio / CachedNetworkImage / Hive）、机型矩阵约束、平台差异决策、深色模式 / RTL / 无障碍 / i18n 适配、状态管理与性能约束。

- 适用：使用 Flutter 框架的 iOS / Android 移动端项目
- 不适用：React Native（生态不同）/ Flutter Web 桌面端（仅部分参考）/ 纯原生 iOS / Android 开发

## 文件清单

| 文件 | 内容 | 强 trigger |
|---|---|---|
| `red-lines.md` | 11 条编码红线（🔴 9 / 🟡 2 — 含 device_matrix / ADR / i18n_a11y / AsyncValue 三态等灵魂红线）| spec 决策 + execute 编码 + review 审查 必读 |
| `operations.md` | 操作步骤 — 项目根预读 / 资产扫描 / 规划提案 / 编码 / 构建验证 | execute 编码 必读 |
| `patterns.md` | 抽象模式 — Provider 类型决策 / Widget 提取 / 平台分流 / 抽象阈值 | spec 决策 + execute 复用 必读 |
| `review.md` | Review 检查清单 — 反方视角 Flutter 四问 + 危险信号 + 自我合理化 | review 审查 必读 |
| `debug.md` | Debug 模式 — 性能 / 卡顿 / Bug 排查必问三件事 + 常见错误根因 | debug 排查 必读 |
| `basics.md` | 项目结构 / 选型清单 / 工具链版本 + 学习资源 | 全阶段 按需 |
| `device-matrix.md` | 特殊主题 — 机型矩阵最小集 + 真机/模拟器约束（红线 #7 配套）| execute 任何 PR 必读 |
| `platform-differences.md` | 特殊主题 — iOS-Android 行为差异 + ADR 模板 + Platform Channels（红线 #8 配套）| execute 涉及平台差异时 必读 |
| `i18n-a11y.md` | 特殊主题 — 国际化 + 无障碍 4 项检查（红线 #9 配套）| execute 涉及 UI 文本 / 图标 / 输入时 必读 |
| `state-management.md` | 特殊主题 — Riverpod 详细约定（命名 / autoDispose / watch vs read / AsyncValue 三态）| execute 涉及状态管理时 必读 |
| `bloc-vs-riverpod.md` | 特殊主题 — BLoC vs Riverpod 选型决策 | spec 决策时 按需 |
| `navigation.md` | 特殊主题 — go_router 路由命名 / 守卫 / 深度链接 | execute 涉及路由时 必读 |
| `theme-styling.md` | 特殊主题 — ThemeData / 颜色 / 文本 / 间距 / 暗黑模式 / 响应式 | execute 涉及样式时 必读 |
| `widget-basics.md` | 特殊主题 — const 规则 + Widget 提取 + 列表性能 | execute 任何 Widget 编码 按需 |
| `keyboard-handling.md` | 特殊主题 — 键盘弹起遮挡处理（红线 #10 配套）| execute 涉及 TextField 时 必读 |
| `scaffolds/scaffold-flutter.md` | Flutter 项目骨架（features 分层 + Riverpod + go_router）| 新建项目时 |
| `templates/page_template.dart` | 完整页面模板（ConsumerWidget + AsyncValue 三态 + retry）| execute 新页面时复制 |
| `templates/riverpod_provider.dart` | Riverpod Provider 模板（FutureProvider / StateNotifierProvider）| execute 新 Provider 时复制 |
| `templates/stateful_widget.dart` | StatefulWidget 模板（含 dispose）| execute 新 stateful Widget 时复制 |
| `templates/stateless_widget.dart` | StatelessWidget 模板（const 构造 + super.key）| execute 新 stateless Widget 时复制 |

## 章节索引（按执行场景路由）

| 执行场景 | 必读文件 | 按需文件 |
|---|---|---|
| z-spec 决策 | `red-lines.md` + `patterns.md` + `device-matrix.md` | `bloc-vs-riverpod.md` / `platform-differences.md` / `basics.md` |
| z-execute 状态管理 | `red-lines.md` + `operations.md` + `state-management.md` | `patterns.md` |
| z-execute 路由导航 | `red-lines.md` + `operations.md` + `navigation.md` | / |
| z-execute 平台适配 | `red-lines.md` + `operations.md` + `platform-differences.md` | `device-matrix.md` |
| z-execute UI / 主题 | `red-lines.md` + `operations.md` + `theme-styling.md` + `i18n-a11y.md` | `widget-basics.md` |
| z-execute 含 TextField | `red-lines.md` + `operations.md` + `keyboard-handling.md` | / |
| dev-review 审查 | `review.md` + `red-lines.md` + `device-matrix.md` + `i18n-a11y.md` | / |
| z-debug bug / 性能 | `debug.md` + `red-lines.md` | `state-management.md` / `platform-differences.md` |
| z-explore 分析 | `review.md` + `basics.md`（轻量审查模式）| / |

## 消费契约（强制门禁 — 流程 skill 必读）

下列为本栈必读范围；同一上下文按[必读资料复用](../../../conventions/habits.md#必读资料复用)补齐，不因再次进入技能而从头重读。

1. 读 `./index.md`（本文件）
2. 按"章节索引"加载必读文件（绝对路径 Read）
3. spec.md 状态追踪段记录"已读 knowledge"清单（含路径 + 时间戳）
4. pre-commit hook 校验记录完整性（lint L12，阶段 5.3 接入）

子代理派遣时：
- 派遣方传 task facts + knowledge_scope_hint，子代理按 B+ 自读所需 knowledge

## LLM 判断是否需要读取

- 项目 CLAUDE.md `## 技术栈` 段声明 `flutter` / `dart` → **必读**
- 任务涉及 `pubspec.yaml` / `lib/` / `*.dart` 文件 → **必读**
- 任务关键词含 Flutter / Widget / Riverpod / BLoC / go_router / freezed / iOS-Android 适配 / 机型矩阵 / 帧率 / jank / 深色模式 / RTL / i18n / VoiceOver / TalkBack → **必读**
- 任务涉及 React Native / 纯原生 iOS / Android → **不读**

## 跨技术栈通用资源（参考）

- `../common/architecture-principles.md` — 跨语言分层与依赖注入测试原则
- `../../../conventions/habits.md` — 验证与验收约定

## 推迟项（manager 跟踪）


