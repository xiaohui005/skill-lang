# Flutter Review 检查清单

## 反方视角 Flutter 四问（跨章节统一）

每个完整流程 / Lite 模式实施完成后**必走**，**在交付回复里明确声明每项检查结论**（不只是默念）。

### 1) 机型矩阵四问（device matrix）

```
□ 低端 Android 帧率多少？（千元机 / 5 年前机型，目标 ≥ 50 fps）
□ 最低支持 OS（minSdkVersion / MinimumOSVersion）跑过吗？
□ 设备性能差异（旗舰 vs 千元机）下行为是否一致？
□ 省电模式 / 后台限制下表现？（动画在低电量下被系统降级）
```

### 2) 平台差异四问（iOS vs Android）

```
□ iOS 和 Android 行为是否一致？（BackHandler / 滑动返回 / 状态栏 / 键盘）
□ iOS-only 库（Cupertino）有 Material 对应吗？反之亦然？
□ Permissions API 的 iOS-Android 差异处理？（相机权限请求时机不同）
□ 字体 / 图标 / 间距在两个平台上是否一致？
```

### 3) 弱网 / 键盘 / 深色 / RTL 四问

```
□ 弱网 / 离线 / 中途切后台行为？（loading / retry / cache 策略）
□ 键盘弹起遮挡输入框？（resizeToAvoidBottomInset + Scrollable + 小屏验证）
□ 深色模式 theme token 全部覆盖？（不要硬编码 Colors.white / Colors.black）
□ RTL 布局测试？（Directionality 包裹根 widget；UI 翻转后仍可用）
```

### 4) 无障碍 / i18n 四问（accessibility & i18n）

```
□ 动态字号（系统字号 200%）下 UI 是否布局崩？
□ 屏幕阅读器（VoiceOver / TalkBack）能否朗读所有交互元素？
□ 至少英中两种 locale 都跑过吗？日期 / 数字 / 货币按 locale 渲染？
□ 图片 / icon 有 semanticsLabel？纯装饰图标用 excludeFromSemantics: true？
```

> 跳过自检 = 把"机型/平台/无障碍/i18n 风险"留给用户在线上发现。Flutter 工作的本质是为不同设备/平台/用户做适配，不是为单个开发机做 demo。

## code-reviewer 派遣检查项（红线兜底）

对照 `../../../skills/z-execute/SKILL.md` `§ 收口审查`，通过 `knowledge_scope_hint` 让审查子代理自读本目录 `red-lines.md`。重点核对：

- 红线 #1：业务状态是否走 Riverpod？是否出现 ChangeNotifier / provider 包？
- 红线 #2：是否出现 Navigator.push 而非 go_router？
- 红线 #3：是否出现 Image.network 而非 CachedNetworkImage？
- 红线 #4：State / Model / Entity 是否用 freezed？是否出现手写 toJson/fromJson？
- 红线 #11：是否所有 AsyncValue 消费点都用 `.when` 三态？error 态是否有 retry button？
- 性能：列表 > 20 条用 ListView.builder？Widget 嵌套 > 5 层提取？
- 禁止清单：是否出现 `dynamic` / `print()` / 硬编码字符串 / `Colors.white` / `Colors.black` 硬编码？

## execution-contract-reviewer 派遣检查项


1. **device_matrix 红线 #7 强制最小集**：≥ 1 iOS（必须含低端）+ ≥ 1 Android（必须含低端）；`minimum_set_satisfied: true`；如 false 必须有 `below_baseline_justification`
2. **emulator_only_acceptable 字段**：production 任务必须 false
3. **平台差异 ADR**：涉及 platform_differences 时必须有 ADR 段
4. **i18n / a11y 段**：6 项 checkbox 是否齐全（不允许叙事描述代替 checkbox）
5. **Widget 拆分**：是否复用现有资产（grep 验证规划提案 `relevant_widgets[].will_extend` 真实存在）

不通过 → 修改重跑，最多 2 轮。

## flutter-tester 派遣检查项

按 `device-matrix.md` 与 spec 设备矩阵在目标设备/模拟器上核验：

- 每台机型按 OS 版本启动
- 跑核心场景（loading / data / error / retry）
- 测 a11y（动态字号 200% / VoiceOver / TalkBack）
- 测 i18n（zh / en / RTL）
- 填 `tested_results` 段（PASS / FAIL + 原因）

## 危险信号

当你发现自己在想以下内容时，立即停下来：

### 团队选型层

- "这个简单场景用 Image.network 就够了" → 红线 #3，没有例外
- "用 provider 包更简洁" → 红线 #1，团队选型是 Riverpod
- "手写 toJson/fromJson 更直观" → 红线 #4，用 freezed + json_serializable
- "这里不需要 AsyncValue.when，直接判 null" → 红线 #11，加载/错误必须显式处理
- "setState 在这里也行" → 仅限纯 UI 本地状态；业务状态走 Riverpod

### 流程层

- "用户已经说清楚了，不用再复述确认" → 停，复述「环境 + 变更 + 机型矩阵」三段成本极低
- "这是小改动，跳过资产扫描" → 停，AI 自判小改动是红线 #6
- "规划提案 user_choice 没回，按推荐项做了" → 停，user_choice null 时禁止编码
- "device_matrix 后面再补" → 停，红线 #7，必须在 tasks.md 中声明
- "iOS-Android 不一致就 if Platform 一下" → 停，红线 #8，必须写 ADR

### Flutter 灵魂层

- "在我 iPhone 14 Pro 上没问题" → 停，红线 #7，必须有低端机测试
- "深色模式以后再适配" → 停，红线 #9，theme token 应一开始就覆盖
- "无障碍只是边缘需求" → 停，红线 #9，动态字号 + screen reader 是基础要求
- "RTL 我们没有阿语用户" → 停，红线 #9，至少要测一次（确保未来不破）
- "键盘遮挡输入框是用户自己滚动一下的事" → 停，红线 #10，小屏必须不遮挡

## 常见的自我合理化

| 借口 | 现实 |
|---|---|
| "这个简单场景用 Image.network 就够了" | 红线 #3，没有例外 |
| "用 provider 包更简洁" | 红线 #1，团队选型是 Riverpod |
| "手写 toJson/fromJson 更直观" | 红线 #4，用 freezed + json_serializable |
| "这里不需要 AsyncValue.when" | 红线 #11，加载/错误必须显式处理 |
| "setState 在这里也行" | 仅限纯 UI 本地状态 |
| "tasks.md 太简单了，我直接知道怎么做" | tasks.md 是沟通文档和 review 关卡 |
| "用户说改个文字是小改动，应该可以跳过流程" | AI 自判小改动是红线 #6，只有用户明文 `--lite` 才走 Lite |
| "device_matrix 等编码完再回填" | 红线 #7，必须先声明再编码（机型矩阵决定哪些场景必测）|
| "iOS-Android 差异就 if Platform 处理" | 红线 #8，必须写 ADR 解释决策 + 代价 |
| "深色模式 / RTL / 无障碍以后再加" | 红线 #9，事后追加成本是事前考虑的 5-10 倍 |
| "反方视角四问过一下就行" | 自检表每一项都要在交付回复里明确声明结论 |
