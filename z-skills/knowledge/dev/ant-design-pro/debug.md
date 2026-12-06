# Ant Design Pro 系统性调试指南

> 热修复分支必读。**铁律**：没有完成根因调查，不得提出修复方案。

## 四阶段流程

### 第一阶段：根因调查

**1. 仔细阅读错误信息**
- 浏览器控制台（Console）：红色错误 + 黄色警告都要看
- 网络面板（Network）：检查 API 请求状态码 / 响应体 / 请求参数
- 终端（Terminal）：`npm run build` 或 `tsc --noEmit` 的编译错误

**2. 确认数据链路**

管理端数据流：

```
后端 API → openapi.json → npm run openapi → src/services/api/ → ProTable request / Form onFinish → 页面渲染
```

每个环节确认数据是否正确：

| 症状 | 先查哪个环节 |
|------|-------------|
| 列表无数据 / 数据格式不对 | Network 面板看 API 响应体，对比 `app.tsx` 拦截器解包后的结构 |
| 类型报错 `Property xxx does not exist on type API.YyyItem` | services 是否最新（重新 `npm run openapi`）|
| 表单提交无反应 | Network 看请求是否发出 / 状态码 / 请求参数格式 |
| 页面白屏 / 路由 404 | `config/routes.ts` 路由配置 + `src/pages/` 目录是否匹配 |
| 权限按钮不显示 | `src/access.ts` 的 key 是否与路由 `access` 字段一致 |
| 编辑弹窗残留上次数据 | 是否设置了 `destroyOnClose: true` |

**3. 检查近期变更**

```bash
git log --oneline -10
git diff HEAD~3 -- config/routes.ts src/pages/ src/services/
```

重点：后端 openapi.json 是否已更新但前端未重新生成 services。

**4. 排除 services 过期**

很多管理端 bug 的根因是 services 与后端不同步：

```bash
npm run openapi
git diff src/services/
```

diff 有变化 → services 过期是根因或原因之一。先更新 services 再看问题是否消失。

### 第二阶段：模式分析

- 在项目中找**相似的、已正常工作的**页面 / 组件作为参考
- 逐行对比：ProTable 的 `request` 返回格式、columns 的 `dataIndex`、Form 的 `name` 字段
- 重点检查 `app.tsx` 拦截器 — 它决定 ProTable 拿到的数据结构

### 第三阶段：假设验证

- 形成单一假设：「我认为 X 是根因，因为 Y」
- 做最小化修改验证（一次只改一个变量）
- 无效 → 形成新假设，不要叠加更多修改

### 第四阶段：实施修复

- 修复根因位置，不在症状处打补丁
- 修复后 `npm run build` + `tsc --noEmit` 验证无回归
- 确认修复后再告知用户

## 3 次修复失败 → 上报

3 次都没解决 → **停下来**告知用户：
- 列出已尝试的 3 种修复及结果
- 说明当前根因判断
- 建议是否需要转入 § 消费架构文档分支（可能涉及 API 契约变更）

## ADP 常见陷阱表

| 现象 | 常见根因 |
|------|---------|
| ProTable 显示空 / `data.list is undefined` | `app.tsx` 拦截器已解包一层，`request` 返回不需要再取 `.data` |
| ProTable 分页不工作 | `request` 返回缺 `total` 字段，或字段名不匹配（`total` vs `count`）|
| ModalForm 编辑时字段为空 | `initialValues` 传入时机不对（弹窗未打开就赋值）/ 缺 `destroyOnClose` / `forceRender` + `initialValues` 联用（红线 #5）|
| 表单提交后列表不刷新 | `onFinish` 成功后未调用 `actionRef.current?.reload()` |
| valueEnum 显示 key 而非文本 | `valueEnum` 定义的 key 类型与数据不匹配（`number` vs `string`）|
| 路由跳转后页面空白 | `config/routes.ts` 的 `component` 路径与 `src/pages/` 目录不匹配 |
| 权限控制无效 | `access.ts` 的 key 与路由 `access` 字段拼写不一致 |
| 编辑表单永远 undefined | `forceRender` + `initialValues` 联用（红线 #5）— 详见 `pro-form.md § 陷阱` |
