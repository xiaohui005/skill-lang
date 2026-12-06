# 组件选择完整规范

## 选择流程

面对任何 UI 需求，按以下顺序决策：

1. 判断需求属于哪个**页面类型**（列表 / 表单 / 详情 / 看板）
2. 找到对应的**推荐组件**（参照下方决策表）
3. 只有当推荐组件文档明确不支持该需求时，才降级到次优选项
4. 降级时在代码注释中说明原因

---

## 页面类型决策表

```mermaid
flowchart TD
    Start([需要什么页面？]) --> Q1{数据列表？}
    Q1 -->|是| ProTable[ProTable + ModalForm/DrawerForm]
    Q1 -->|否| Q2{详情展示？只读}
    Q2 -->|是| ProDesc[ProDescriptions + ProCard]
    Q2 -->|否| Q3{表单提交？}
    Q3 -->|是| Q4{是主任务？多步骤？}
    Q4 -->|是| Page[独立页面 ProForm / StepsForm]
    Q4 -->|否| Q5{需要参考上下文？复杂交互？}
    Q5 -->|是| Drawer[DrawerForm]
    Q5 -->|否| Modal[ModalForm]
    Q3 -->|否| Q6{数据看板？}
    Q6 -->|是| Dashboard[ProCard + @ant-design/plots]
    Q6 -->|否| Q7{AI 对话？}
    Q7 -->|是| AI[@ant-design/x]
    Q7 -->|否| Misc[ProCard + 基础组件]
```

---

## Modal / Drawer / 独立页面：完整判断规则

### ModalForm — 适用场景

**满足以下所有条件时使用：**
- 操作是列表页的附属动作（新建、快速编辑）
- 字段均为基础类型（文本、选择、日期），无复杂联动
- 用户完成操作后立即返回列表，无需停留
- 字段数量较少（通常 ≤ 6 个，但字段类型和交互复杂度优先于数量）

**典型场景：**
- 新建一个简单实体（名称 + 状态 + 描述）
- 快速修改单个字段（审核通过/拒绝 + 备注）
- 确认操作（带原因输入的删除确认）

### DrawerForm — 适用场景

**满足以下任一条件时使用：**
- 字段较多或有联动（省/市/区级联、条件显示/隐藏字段）
- 含文件上传、富文本、嵌套列表等复杂控件
- 编辑时用户需要对照列表中其他数据参考
- 操作完成后用户可能需要继续编辑（如创建后立即配置详情）

**典型场景：**
- 编辑用户详情（基础信息 + 角色 + 权限配置）
- 商品信息编辑（基础 + 分类 + 图片上传）
- 配置类编辑（多个分组，含条件逻辑）

### 独立页面（ProForm / StepsForm）— 适用场景

**满足以下任一条件时使用：**
- 表单本身是独立的业务主体（不从属于某个列表）
- 需要多步骤向导（StepsForm），步骤间有数据依赖
- 字段非常多（通常 > 15 个），或有多个分组
- 包含富文本编辑器、大量嵌套数据、文件管理等
- 用户需要在表单内导航（选项卡、侧边栏）

**典型场景：**
- 创建活动/营销页（基础信息 → 受众设置 → 内容编辑 → 确认）
- 系统设置页（多分组配置）
- 复杂申请流程（多步骤）

---

## ProComponents vs Ant Design 基础组件

| 需求 | 优先使用 | 降级条件（不得无故降级） |
|------|----------|-------------------------|
| 数据列表 | `ProTable` | 极特殊的自定义渲染，ProTable 完全无法实现 |
| 新建/编辑表单 | `ModalForm / DrawerForm / ProForm` | 极复杂的自定义布局，ProForm 无法支持 |
| 详情展示 | `ProDescriptions` | 字段少且完全自定义排版 |
| 卡片容器 | `ProCard` | 无容器语义，纯布局 div |
| 操作按钮组 | `Space` + `Button` | — |
| 状态标签 | 用 `valueEnum` in ProTable 列 / `Tag` | — |
| 图表 | `@ant-design/plots` | 需要特定图表类型 plots 不支持 |

---

## 表单项组件选择

| 数据类型 | 推荐组件 | 备注 |
|----------|----------|------|
| 单行文本 | `ProFormText` | |
| 多行文本 | `ProFormTextArea` | 加 `fieldProps={{ showCount, maxLength }}` |
| 密码 | `ProFormText.Password` | |
| 数字 | `ProFormDigit` | |
| 金额 | `ProFormMoney` | |
| 下拉选择 | `ProFormSelect` | 支持 `request` 远程数据 |
| 多选 | `ProFormSelect` + `mode="multiple"` | |
| 单选组 | `ProFormRadio.Group` | 选项少（≤5）时使用 |
| 多选框组 | `ProFormCheckbox.Group` | |
| 开关 | `ProFormSwitch` | |
| 日期 | `ProFormDatePicker` | |
| 日期时间 | `ProFormDateTimePicker` | |
| 日期范围 | `ProFormDateRangePicker` | |
| 级联选择 | `ProFormCascader` | |
| 树形选择 | `ProFormTreeSelect` | 支持 `request` 远程数据 |
| 文件上传 | `ProFormUploadButton` / `ProFormUploadDragger` | |
| 评分 | `ProFormRate` | |
| 滑块 | `ProFormSlider` | |

---

## 边界情况说明

### "字段数量"不是唯一判断依据

6 个字段的表单如果含文件上传 + 级联选择 + 实时校验，比 10 个简单文本字段更应该用 DrawerForm。
**字段交互复杂度 > 字段数量**。

### ModalForm 字段数限制参考

Modal 的视觉高度有限，当字段超过一屏（需要滚动）时，考虑改为 DrawerForm。

### 嵌套弹窗

ModalForm 内不要再嵌套 ModalForm，改用 DrawerForm 或独立页面。

### ProTable 无搜索需求

即使不需要搜索过滤，仍使用 ProTable。关闭搜索栏：`search={false}`。

### 纯展示列表（无操作）

仍使用 ProTable，关闭工具栏：`toolBarRender={false}`，关闭搜索：`search={false}`。
