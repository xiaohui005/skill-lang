# Flutter Debug 模式

## 调试前必问三件事（性能 / 卡顿 / Bug 排查通用）

当用户的需求是性能 / 卡顿 / jank / 帧率 / 调试 / Bug 排查类（如 "App 卡顿"、"列表 jank"、"启动慢"），**必须**先追问到三件事再进入复述确认 — 不能用"我看代码自己分析"代替：

| 必问字段 | 不能跳过的原因 |
|---|---|
| **具体机型** | "Flutter 卡顿"在 iPhone 14 Pro vs Redmi 9 上根因可能完全不同（GPU vs CPU vs 内存）|
| **OS 版本** | iOS 17 vs iOS 16 / Android 13 vs Android 11 系统行为差异显著（特别是动画 / 调度）|
| **复现场景** | "首屏加载慢" / "某列表滑动 jank" / "退到后台再回来卡" — 路径不同决定排查方向 |

如果用户给出的是"App 卡"、"很慢"、"有 Bug"这类极简描述，**必须追问以上三项**，不允许自行假设。

## 热修复工作流

1. 根因调查（不修复）
2. 模式分析 + 假设验证（在用户报告的低端机型复现）
3. 实施修复
4. 反方视角四问 + code-reviewer + flutter-tester（按机型矩阵）

**没有完成根因调查，不得提出修复方案。**
**3 次修复失败 → 停下来上报用户。**

范围越界（需新增 Widget / 改 Provider 类型 / 改路由 / 改 theme token / 改 l10n）→ 停止 → 转入完整流程分支。

## 常见根因模式

### 1) Widget 过度重建（性能）

| 现象 | 根因 | 修复 |
|---|---|---|
| 列表滑动卡顿 | ListView + children 而非 ListView.builder | 换 ListView.builder |
| 整个页面频繁重建 | 顶层 setState 触发整树重建 | 拆 Riverpod Provider，局部 watch |
| Provider 监听整个对象但只用一个字段 | 未用 `.select` 精确监听 | `ref.watch(provider.select((s) => s.field))` |
| 静态文字未加 const | build 中重新创建 Widget 对象 | 字面量 Widget 加 const |

### 2) FutureBuilder / FutureProvider 反复触发

| 现象 | 根因 | 修复 |
|---|---|---|
| 每次 build 触发新请求 | `FutureBuilder(future: fetchUser())` 在 build 中调用 | 改 Riverpod FutureProvider 或 initState 中赋值 future |
| 离开页面请求仍在跑 | 未用 autoDispose + 未取消 token | `FutureProvider.autoDispose` + `ref.onDispose(() => cancelToken.cancel())` |
| 循环依赖死循环 | A watch B，B watch A | 提取共享 Provider，A/B 各自 watch shared |

### 3) 内存泄漏

| 现象 | 根因 | 修复 |
|---|---|---|
| 退页面后内存不释放 | `StreamSubscription` / `AnimationController` / `TextEditingController` 未 dispose | `dispose()` 中逐个 cancel / dispose |
| 异步回调中 setState 崩溃 | `await` 后 widget 已 unmount | `if (!mounted) return;` 检查 |
| BuildContext 跨异步使用崩溃 | 异步操作后 context 失效 | `if (!mounted) return;` 检查或改用 ref |

### 4) AsyncValue 三态错误

| 现象 | 根因 | 修复 |
|---|---|---|
| 加载时崩溃 | `userAsync.value!.name` 在 loading 时是 null | `.when(loading:, error:, data:)` 三态穷举 |
| 出错只显示 "出错了" 文案 | error 态没有 retry button（红线 #11）| `error: (e, st) => ErrorView(onRetry: () => ref.invalidate(provider))` |
| empty 态显示空白页 | data 为空集合时未独立判断 | 在 `data:` 分支判 `list.isEmpty` 显示 EmptyView |

### 5) ref.watch vs ref.read 误用

| 现象 | 根因 | 修复 |
|---|---|---|
| build 中改了状态 UI 不更新 | build 中用 `ref.read` | build 中改 `ref.watch` |
| 事件回调中用 watch 重复触发 | 事件中用 `ref.watch`（实际只需当前值）| 事件中改 `ref.read` |

### 6) ShellRoute 跳转丢失底部导航

| 现象 | 根因 | 修复 |
|---|---|---|
| Tab 页跳详情后 Tab 消失 | `context.go('/product/123')` 替换整栈 | `context.push('/product/123')` 保留 Shell |

### 7) 平台差异未处理

| 现象 | 根因 | 修复 |
|---|---|---|
| Android 物理返回键无响应 | 只考虑 iOS 滑动返回 | 写 ADR + Android 用 `WillPopScope` / `BackHandler` |
| iOS 相机权限弹窗时机不对 | 未调用 `permission_handler` | 用 `permission_handler` 统一管理 + Info.plist 配置 |
| 弱网图片加载死等 | 没用 CachedNetworkImage 的 errorWidget | `CachedNetworkImage(errorWidget: ...)` |

## 调试工具

| 工具 | 场景 | 命令 |
|---|---|---|
| Flutter DevTools | 性能 / 内存 / Widget Inspector | `flutter pub global activate devtools` 后 `dart devtools` |
| Performance overlay | 实时帧率 | `MaterialApp(showPerformanceOverlay: true)` |
| flutter analyze | 静态分析 | `flutter analyze` |
| dart fix | 自动修复 lint | `dart fix --apply` |
| flutter test --coverage | 测试覆盖率 | `flutter test --coverage` |
| flutter doctor | 环境检查 | `flutter doctor -v` |

## 复盘范式

bug 修复完成后，在 tasks.md 末尾追加：

```markdown
## 复盘
- 根因：{一句话}
- 涉及红线：{红线 #N（如有）}
- 修复涉及文件：{文件列表}
- 测试机型：{真机型号 + OS 版本}
- 防回归：{加单测 / 加 lint / 加 review checklist}
```
