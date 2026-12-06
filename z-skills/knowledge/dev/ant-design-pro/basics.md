# Ant Design Pro 项目基础

## 技术栈速查

| 类别 | 选型 |
|---|---|
| 框架 | Ant Design Pro v5 + `@umijs/max` 4.x |
| Pro 组件 | `@ant-design/pro-components`（ProTable / ProForm 系列 / ProCard / ProDescriptions）|
| 图表 | `@ant-design/plots` |
| AI 组件 | `@ant-design/x` |
| OpenAPI 生成 | `@umijs/openapi`（`generateService` 脚本方式）|
| 路由配置 | `config/routes.ts` |
| 权限定义 | `src/access.ts` |
| 运行时配置 | `src/app.tsx`（含 `responseInterceptors`）|

## 关键目录约定

```
项目根/
├── config/
│   └── routes.ts            ← 路由配置（path / name / access / component / icon）
├── src/
│   ├── access.ts            ← 权限定义（initialState → 权限对象）
│   ├── app.tsx              ← 运行时配置 + responseInterceptors
│   ├── pages/               ← 页面目录
│   │   └── User/            ← 一个页面一个目录
│   │       ├── index.tsx    ← 页面主文件
│   │       └── service.ts   ← 业务封装（不修改生成的 services）
│   ├── services/
│   │   ├── api/             ← openapi 生成（**勿手动修改**）
│   │   │   ├── index.ts
│   │   │   ├── typings.d.ts
│   │   │   └── XxxController.ts
│   │   └── dict.ts          ← valueEnum / 字典定义
│   ├── components/          ← 自定义跨页面组件
│   └── hooks/               ← 自定义 hooks
├── docs/
│   ├── backend-api/         ← 新规范 openapi.json 路径
│   │   ├── admin-api.json
│   │   └── app-api.json
│   └── openapi.json         ← 旧项目兼容路径
└── scripts/
    └── openapi.js           ← @umijs/openapi generateService 脚本
```

## 三层权限体系

| 层级 | 实现位置 | 控制粒度 |
|------|----------|----------|
| 路由级 | `config/routes.ts` 的 `access` 字段 | 整个页面不可访问（显示 403）|
| 组件级 | `useAccess()` + `<Access>` 组件 | 按钮 / 操作项不可见/不可用 |
| 数据级 | 后端 API 控制 | 数据可见范围（前端不负责）|

详见 `access-control.md`。

## 组件层级规则

按优先级选择：

| 优先级 | 类别 | 典型组件 | 适用场景 |
|--------|------|----------|----------|
| 1 | ADP 高级组件 | ProTable / ProForm 系列 / ProCard / ProDescriptions | 列表 / 表单 / 详情 / 卡片容器 |
| 2 | ADP 生态扩展 | @ant-design/plots / @ant-design/x | 图表 / AI 交互 |
| 3 | Ant Design 基础 | Table / Form / Card / Modal / Tag / Button | 无对应高级组件时 |
| 4 | 自定义 HTML/CSS | div / span | 上述均无法满足，须说明原因 |

**常用场景必选组件（不接受降级）**：

| 需求 | 必用组件 |
|------|----------|
| 数据列表展示 | `ProTable` |
| 新建 / 编辑表单 | `ModalForm` / `DrawerForm` / `ProForm` |
| 卡片容器 / 看板布局 | `ProCard` |
| 图表（折线、柱状、饼图等） | `@ant-design/plots` |
| AI 对话 / 消息气泡 | `@ant-design/x` |

详细决策树和边界情况见 `component-selection.md`。

## 输出物路径规范

| 产出物 | 路径 | 说明 |
|--------|------|------|
| 编码产出 | 前端项目 `config/` + `src/` 各目录 | 路由 / 页面 / 组件 / 权限 |

## 学习资源

- Ant Design Pro 官方：https://pro.ant.design/
- ProComponents：https://procomponents.ant.design/
- @ant-design/plots：https://ant-design-charts.antgroup.com/
- @ant-design/x：https://x.ant.design/
- Umi Max：https://umijs.org/docs/max/introduce
