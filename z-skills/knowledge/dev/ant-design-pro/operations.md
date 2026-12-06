# Ant Design Pro 操作步骤

涵盖 spec 读取 / 字段对齐 / 资产扫描 / 规划提案 / tasks.md 编写 / services 生成 / 编码 / review / 测试 等环节的命令模板和操作要点。

完整场景路由见 `index.md`；红线见 `red-lines.md`。

---

## 1. 定位并读取架构 spec

读取 `docs/dev-spec/spec/INDEX.md`，找状态为 `Draft` 的 spec。多个 Draft → 询问用户；INDEX.md 不存在 → 回退扫描 `docs/dev-spec/spec/` 取最新文件。

读取目标 spec，重点关注：
- 管理端页面需求：要新增/修改哪些页面、页面类型（列表 / 表单 / 详情 / 看板）
- API 接口清单：路由 / 请求-响应字段 → 用于确认 openapi.json 覆盖范围和数据绑定
- 权限要求：哪些页面 / 操作需要权限控制
- 数据模型：字段含义 / 枚举值 → 用于列配置和表单项设计

同时扫项目现状：
1. 扫 `config/routes.ts` 和 `src/pages/` 确认已有页面，避免重复创建
2. 读 `src/app.tsx` 中的 `responseInterceptors` 记录解包逻辑（决定 `res.list` 还是 `res.data.list`）

## 2. 字段清单 + 枚举值映射对齐（硬关卡）

澄清完后、tasks.md 设计前必做：

1. **字段清单复述**：列出本次页面要展示 / 编辑的所有字段（名称 + 类型 + 含义），让用户对照确认
   - 例：「用户管理列表展示：id、name、phone、type（用户类型）、status（封禁状态）、lastLoginAt」
2. **枚举值映射对齐**：对所有枚举字段列「值 → 中文」映射
   - 例：「用户类型枚举：0=游客 / 1=普通用户 / 2=微信开放平台 / 3=苹果用户 / 4=公众号快照 / 99=系统用户」
3. **特殊状态字段补全**：状态字段是否需附属信息？例：「封禁状态需要封禁时间和原因，未封禁则隐藏」
4. **等用户明确回复"字段映射正确"** 才能进 tasks.md 编写


## 3. 资产扫描（A 层硬关卡）


输出 JSON 含：
- `components[]`：项目自定义组件 + props_summary
- `pro_components_used[]`：项目实际用的 Pro 系列组件 + 使用次数
- `dicts[]`：现有字典 / valueEnum 定义
- `hooks[]`：现有 hooks
- `services_apis[]`：现有 API 调用包装

读完输出 markdown 表（A/B 层格式一致）：

| 类别 | 名称 | 复用决策 | reasoning |
|---|---|---|---|
| relevant_components | ConfirmAction | will_reuse=true | 本次确认弹窗复用 |
| pro_components_to_use | ProTable / ModalForm | use | 列表 + 编辑表单标准组合 |
| dicts_to_reference | UserTypeEnum (`src/services/dict.ts`) | reference | — |
| hooks_to_reuse | useTableActions | reuse | — |

> 硬规则：AI 必须真实查询。code-reviewer 子代理会 grep 验证 `will_reuse: true` 真实存在。

## 4. 组件规划提案（B 层 — 用户必须 explicit choice）

为每个页面 / 弹窗 / 表单输出 markdown 规划提案。多 page 场景：每 page 顶部摘要表 + 折叠详情。

**示例**（"用户管理列表页"）：

| 候选 | 一句话核心 | 推荐 |
|---|---|---|
| A | ProTable + ModalForm（新建）+ DrawerForm（编辑，字段 ≥ 5）| ✅ |
| B | ProTable + 全部 ModalForm（新建+编辑）| |

> 推荐项加粗。多 page 时通常 "全 A" 一字默认；个别要换再调。

每个候选含：
- approach（组件组合）
- layout（搜索 / 表格 / actions 列布局）
- interactions（搜索、新建、批量、行编辑）
- reasoning（≥ 50 字）

**抽象决策**（多 page 时合并末尾一张表）：

| pattern | occurrences | decision | target | reasoning |
|---|---|---|---|---|
| 用户类型 valueEnum（0=游客 / ...）| 3 | reuse_existing | src/services/dict.ts UserTypeEnum | 已存在字典 |

`user_choice: null` 时**禁止**进 tasks.md。多 page 支持 "全 A" / "A/A/B/A..." 一字默认；candidates ≥ 2 + reasoning ≥ 50 字；`occurrences_in_codebase` 必须 grep 验证；`decision` 三选 `reuse_existing` / `abstract_new` / `no_abstract_yet`。

**禁止**把候选 approach + reasoning 全嵌套在 JSON 块。

## 5. 编写 tasks.md

产出路径：`spec.md §7 Tasks 段`（日期和任务名沿用架构 spec 文件名）。

按 `../../../skills/z-spec/assets/spec-template.md` `§7 任务拆解` 填充。**先扫 `docs/dev-spec/spec/` 已有任务**：相似功能（如都涉及列表 + 表单）→ 参考既有 spec 的任务拆分粒度。

按类型填写，**不得只写任务名**：

**列表页类**：
```
页面：用户管理列表
路由：/users，access: canViewUser
组件：ProTable<API.UserItem>
数据源：UserController.listUser
列配置：id(ID)、name(姓名)、phone(手机号)、status(状态, valueEnum)、createdAt(创建时间)
工具栏：新建按钮（触发 ModalForm）、批量删除
搜索：keyword(关键词)、status(状态下拉)
```

**表单类**（新建/编辑）：
```
表单：新建用户
组件：ModalForm（字段 ≤ 5 个，基础类型）
提交：UserController.createUser
字段：name(姓名, 必填)、phone(手机号, 必填, 11位)、email(邮箱, 选填)、role(角色, 下拉)
```

**看板类**：
```
页面：数据概览看板
路由：/dashboard，access: canViewDashboard
组件：ProCard + @ant-design/plots
数据源：DashboardController.getOverview
图表：订单趋势(Line)、分类占比(Pie)、今日指标(StatisticCard)
```

**详情页类**：
```
页面：订单详情
路由：/orders/:id，access: canViewOrder
组件：ProDescriptions + ProCard
数据源：OrderController.getOrder
字段：orderId、status、items(子表格)、createdAt
```

字段和路由从 spec 提取，不要自己推导。

## 6. 生成 services（硬关卡）

**定位 openapi.json**：
1. 扫 `docs/backend-api/` 查 `*-api.json`（新规范）
2. 未找到 → 回退扫 `docs/openapi.json` / `swagger.json`（旧项目）
3. 多个 → 确认对应本次任务的 API 入口；找不到 → 必须询问用户，不得猜测路径，不得自行创建

**确认是最新版本**：
```bash
git log --oneline docs/backend-api/
# 或
git log --oneline docs/openapi.json
```
不确定 → 询问用户是否需要从后端重新生成。

**生成 services**：
```bash
npm run openapi
```

**验证**：
- exit code 0
- `src/services/api/` 下存在 `.ts` 文件
- `src/services/api/typings.d.ts` 中存在本次任务相关的类型定义

**字段含义对齐检查**（services 生成成功后必做）：
```bash
node -e "const o=require('./docs/backend-api/admin-api.json'); console.log(Object.entries(o.definitions).filter(([k])=>k.includes('User')).map(([k,v])=>k+': '+JSON.stringify(v.properties).slice(0,200)).join('\n'));"
```

将 openapi.json 字段注释与 spec 描述、第二步复述的枚举映射对照：
- 枚举值是否一致？
- 字段含义是否一致？

发现不一致 → 停下来追问架构师补 spec / 后端补 openapi 注释，**不要凭印象写中文标签**。

> 详细生成配置见 `openapi-workflow.md`。

## 7. 编码

按 tasks.md 阶段顺序执行。每完成一个子任务立即勾选 checkbox。阻塞 → 记录到 tasks.md「阻塞项」表，不强行推进。

**编码时按场景查阅对应指南（先查，再写）**：

| 编码内容 | 查阅 |
|---------|------|
| ProTable 列表页 | `pro-table.md` + `templates/protable-list.tsx` |
| ProForm / ModalForm / DrawerForm | `pro-form.md` + `templates/modal-form.tsx` |
| 图表 / 看板 | `charts.md` |
| AI 组件（对话、气泡）| `ai-components.md` |
| 路由与权限 | `access-control.md` + `templates/routes.ts` |
| 响应格式适配 | `response-adapter.md` |
| openapi 生成配置 | `openapi-workflow.md` |
| 组件选择决策 | `component-selection.md` |
| 以上无对应指南 | 搜索互联网 / context7 |

**编码决策规则**：
- **实现列表页时**：按组件层级规则选择 ProTable，配置 columns / request / search
- **实现表单时**：按组件选择规范决定 ModalForm / DrawerForm / 独立页面
- **导入 API 函数时**：从 `@/services/api/XxxController` 导入，不手写 request
- **定义类型时**：使用 `API.XxxItem` / `ProColumns<API.XxxItem>[]`，不手写 interface。即使纯设计阶段也用 `API.XxxItem` 占位
- **访问响应数据时**：参照第 1 步读取的 `app.tsx` 拦截器，确认数据路径（`res.data` vs `res.data.list`）

## 8. 派遣 reviewer / tester 子代理

- 完成一个完整功能块 → 对照 `review.md` 与 `../../../skills/z-execute/SKILL.md` `§ 收口审查` 执行独立审查
  - Major / Minor → 直接修复重 review
  - Critical（API 契约不匹配 / 权限遗漏）→ 上报用户确认后修复
- 全部任务完成 → 按 spec 验收命令执行构建、类型检查与页面联调核验
  - PASS → 完成
  - FAIL → 修复后重跑
  - PARTIAL PASS → 告知用户缺失项，由用户决定是否修复

测试通过后提醒用户："所有页面已完成并通过测试。如果全部前后端工作均已完成，建议使用 dev-architect 归档分支更新 ARCHITECTURE.md。"
