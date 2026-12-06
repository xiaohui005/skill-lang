# Flutter device_matrix 强制最小集（红线 #7 配套）

## 灵魂解释

Flutter 项目事故的 80% 不在"功能写得对不对"，而在「低端 Android 卡 / iOS-Android 行为不一致 / 弱网键盘深色 RTL 没考虑」。**device_matrix 是 Flutter 灵魂红线**：PR 必须声明 ≥ 1 iOS（含低端） + ≥ 1 Android（含低端），不可妥协。

## 最小集要求

| 平台 | 最小集 | 不达标处理 |
|---|---|---|
| iOS | ≥ 1 台，**至少 1 台是低端** | 仅给"我的 iPhone 14 Pro"不够，必须补 iPhone SE / 较旧机型 |
| Android | ≥ 1 台，**至少 1 台是低端** | 仅给"我的 Pixel 7"不够，必须补千元机 / 5 年前机型（如 Redmi 9 / Galaxy A 系列）|
| 真机 vs 模拟器 | production 必须真机；非 production 可声明 `emulator_only_acceptable: true` 但需用户明确确认 |

## 用户只给一台机型时的追问模板

> 「device_matrix 红线 #7 要求至少 1 iOS（含低端）+ 1 Android（含低端）。当前你只给了 Pixel 7，请补充：
>   - iOS：至少一台低端（如 iPhone SE 3rd gen / iPhone 11）
>   - Android 低端：可用 Redmi 9 / 千元机 / 5 年前 Pixel
>   或明确选择不补足（视为越线，需走 § 偏离 SLA 流程）」

**不允许**用户口头说"我们用户都是高端机"绕过 — 实测低端 Android 占大盘 30-50% 的应用不在少数。必须用户**明文授权** device_matrix 不达标 + 在 tasks.md 中显式标注 `device_matrix_below_baseline: true` + 列明业务理由。

## 规划提案 device_matrix 段（B 层必填）

顶部表（关键字段必显）：

| 字段 | 值 |
|---|---|
| minimum_set_satisfied | true |
| emulator_only_acceptable | false |
| below_baseline_justification | (null) |

折叠详情（≥ 3 机型测试矩阵）：

| platform | device | os | role |
|---|---|---|---|
| iOS | iPhone SE (3rd gen) | iOS 16 | 低端 |
| Android | Pixel 6a | Android 13 | 中端 |
| Android | Redmi 9 | Android 11 | 低端 |

## tasks.md device_matrix 段（红线 #7 必填）

```yaml
device_matrix:
  ios:
    - { device: "iPhone SE (3rd gen)", os: "iOS 16", role: "低端" }
  android:
    - { device: "Pixel 6a", os: "Android 13", role: "中端" }
    - { device: "Redmi 9", os: "Android 11", role: "低端" }
  tested_results:
    - { device: "iPhone SE (3rd gen)", verdict: "PASS" }   # 编码完成后填
    - { device: "Pixel 6a", verdict: "PASS" }
    - { device: "Redmi 9", verdict: "FAIL（图片轮播低端 Android 滑动 jank ~30fps）" }
```

## 反方视角机型矩阵四问

```
□ 低端 Android 帧率多少？（千元机 / 5 年前机型，目标 ≥ 50 fps）
□ 最低支持 OS（minSdkVersion / MinimumOSVersion）跑过吗？
□ 设备性能差异（旗舰 vs 千元机）下行为是否一致？
□ 省电模式 / 后台限制下表现？（动画在低电量下被系统降级）
```

## 真机 / 模拟器选择规则

- **production 任务**：`emulator_only_acceptable: false`（必须真机）
- **非 production 任务**：可设 `emulator_only_acceptable: true`，需用户明确确认
- 模拟器无法测：低端机性能 / 真实弱网 / 电池温度 / 后台限制 / 真实摄像头 - 这些场景**必须真机**

## 推荐机型库

| 平台 | 低端代表 | 中端代表 | 旗舰代表 |
|---|---|---|---|
| iOS | iPhone SE (3rd gen) / iPhone 11 | iPhone 13 | iPhone 14 Pro / 15 Pro |
| Android | Redmi 9 / Galaxy A 系列 / 5 年前 Pixel | Pixel 6a / 7a | Pixel 8 Pro / Galaxy S 系列 |
