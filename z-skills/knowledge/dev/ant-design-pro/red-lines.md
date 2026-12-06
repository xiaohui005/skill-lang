# Ant Design Pro 编码红线

涵盖 services 纪律 / 组件纪律 / 类型纪律 / 表单陷阱 / 权限保护 / access 反向约束。

| # | 规则 | 强度 | 违反后果 | 适用场景 |
|---|---|---|---|---|
| 1 | 禁止手写 API 请求函数（`request('/api/xxx')` / `axios.get`），必须通过 openapi 生成 services | 🔴 硬约束 | 类型与后端漂移 / 重复封装 / 后续 refactor 受阻 | 任何调用后端接口的代码 |
| 2 | 禁止修改 `src/services/api/` 下的生成文件，封装逻辑放页面目录的 `service.ts` | 🔴 硬约束 | `npm run openapi` 下次会覆盖业务封装 | services 生成后追加业务逻辑 |
| 3 | 禁止用 `<Table>` / `<Form>` 实现列表/表单，必须用 ProTable / ProForm 系列 | 🔴 硬约束 | 失去 ADP 标配（分页 / 搜索 / 工具栏 / 一致 layout）| 列表页、新建/编辑表单 |
| 4 | 禁止手写完整 `interface XxxItem { ... }`，必须用 `API.XxxItem` 占位类型 | 🔴 硬约束 | 与生成类型双轨，后续接手者误以为同步 | 任何引用业务实体类型处 |
| 5 | 编辑表单（ModalForm / DrawerForm 受控模式）禁止 `forceRender` + `initialValues` 联用，用 `destroyOnClose: true` + 受控 open | 🔴 硬约束 | initialValues 锁定首次 mount 时的 undefined，后续编辑表单空白 | DrawerForm / ModalForm 受控编辑模式 |
| 6 | 不得擅自移除页面 / 操作的权限保护代码（`access:` / `<Access>` / `useAccess()`） | 🔴 硬约束 | 生产环境留越权访问漏洞；正确做法是补全 `access.ts` 权限定义 + 给当前管理员角色配置该权限 | routes.ts、页面 / 操作权限门控 |
| 7 | 不得擅自给路由 / 菜单 / 操作**补加** access 字段或改变默认权限策略 — 必须先 grep 临近注释（`// 首页` / `// 默认` / `// 产品决策` / `// 不加 access` / `// 任何` / `// 登录态` / `// 公开` / `// 开放`）+ Read 命中行 ±5 行 + 复述判断含具体路由名 + 等用户明确肯定（含路由名 / 权限名）才能改 | 🔴 硬约束 | 误把产品有意为之的开放路径加门控，违反产品决策 | 改 access 字段 / 调整路由权限策略前 |
| 8 | tasks.md 不写「关键设计决策」/「实施决策」章节（决策属 spec）| 🔴（v3 流程）| lint L9 阻止 commit | 编写 tasks.md 时 |
| 9 | AI 不允许自主判定「小改动」绕 spec（Lite 仅用户明文 `--lite` 或「这是小改动，走 Lite 模式」）| 🔴（v3 流程）| 流程纪律破坏 / Lite 模式滥用 | 任何"改动量评估"时 |

---

## access 改动硬关卡（红线 #7 操作步骤）

判断要不要给某路由 / 菜单 / 操作**加** access 字段、**改变默认权限策略**前，**必须**：

1. **grep 配置文件临近注释**（`routes.ts` / `access.ts` / `config.tsx` 等），关键词：
   - `// 首页` / `// 默认` / `// 产品决策` / `// 不加 access`
   - `// 任何` / `// 登录态` / `// 公开` / `// 开放`
   - **必须把 grep 命令和实际输出 paste 到对话**（用户声称"我看过注释了" 不替代 AI 自核）
2. **Read 命中行上下 ±5 行**，识别产品有意为之的开放路径，并引用具体行号给用户看
3. **复述判断含具体路由名**：当前路由 `/dashboard` 的现状是 Y（如 "routes.ts:23 上方注释明确不加 access 是产品决策"），我打算改为 Z（必须含路由路径 / 权限名等具体名字，禁止用"那个路由"/"X 路由"通用代词）
4. **得到用户明确肯定**后才能改 — 用户回 "嗯 / 可以 / 你看着办" 是模糊回应，必须追问到含路由名 / 权限名的明确肯定

**禁止**：
- 仅看 access 字段缺失就判断要补（可能是产品决策开放路径）
- 自作主张移除已有 access 门控（红线 #6 已禁，保留）

正反例 + 决策树见 `access-control.md` § 反例：未读临近注释判断错权限。


---

## 红线 #5 反例补充（forceRender + initialValues）

详细 forceRender 反例 + 正确用法见 `pro-form.md § 陷阱：forceRender + initialValues 联用导致编辑取 undefined`。


---

## 红线 #6 反例补充（不擅自删 access）

详细反例（删 access prop 转嫁越权漏洞）+ 正确处理（保留 access + 补全权限定义 + 配置角色权限）见 `access-control.md § 反面例子：访问被拒不要删 access 检查`。

