# OpenAPI 工作流程指南

基于 OpenAPI 规范自动生成 API Services，与 go-zero 后端无缝对接。

## 端到端流程

```
后端 .api 文件 → goctl + goctl-swagger 生成 openapi.json → 前端 npm run openapi → 生成 TS services/types → 开发页面
```

---

## 1. openapi.json 从哪来

后端使用 go-zero 框架，openapi.json 由 `goctl-swagger` 插件从 `.api` 文件生成：

```bash
# 后端执行（推荐）
make swagger

# 或手动执行（每个 API 入口独立导出）
goctl api plugin -plugin goctl-swagger="swagger -filename {entry}-api.json" \
  -api app/api/desc/{entry}.api -dir docs/backend-api/
```

生成后文件位于：
- **新规范**：`docs/backend-api/{entry}-api.json`（如 `admin-api.json`、`app-api.json`）
- **旧项目**：`docs/openapi.json`（兼容）

> 每次后端 `.api` 文件变更后，必须重新生成并同步此文件。

---

## 2. 前端 OpenAPI 配置

> **重要**：`@umijs/plugin-openapi` 1.x 与 `@umijs/max` 4.x 不兼容（`api.addMiddewares is not a function`），不要在 `config/config.ts` 中配置 `openAPI` 字段。使用 `@umijs/openapi` 的 `generateService` 脚本方式生成。

### 安装依赖

```bash
npm install @umijs/openapi --save-dev
```

### scripts/openapi.js

```javascript
const { generateService } = require('@umijs/openapi');

generateService({
  requestLibPath: "import { request } from '@umijs/max'",
  schemaPath: '../docs/openapi.json',  // 相对于脚本文件的路径
  serversPath: './src/services',
  projectName: 'api',
  mock: false,
});
```

### package.json

```json
{
  "scripts": {
    "openapi": "node scripts/openapi.js"
  }
}
```

### 多 API 入口

后端可能有多个 API 入口（如 admin 后台 + app 用户端），每个入口导出独立的 openapi.json：

```javascript
// scripts/openapi.js
const { generateService } = require('@umijs/openapi');

// admin 后台 API
generateService({
  requestLibPath: "import { request } from '@umijs/max'",
  schemaPath: '../docs/backend-api/admin-api.json',  // 新规范路径
  serversPath: './src/services',
  projectName: 'api',
});

// app 用户端 API（如有）
generateService({
  requestLibPath: "import { request } from '@umijs/max'",
  schemaPath: '../docs/backend-api/app-api.json',
  serversPath: './src/services',
  projectName: 'appApi',
});
```

> 旧项目使用 `../docs/openapi.json` 单文件路径，功能不受影响。

---

## 3. 生成 Services

```bash
cd <前端项目目录> && npm run openapi
```

生成的文件结构：

```
src/services/
└── api/
    ├── index.ts              # 导出所有 API
    ├── typings.d.ts          # TypeScript 类型定义（namespace API）
    ├── UserController.ts     # 按 Controller 分组的 API 方法
    └── OrderController.ts
```

生成的代码示例：

```typescript
// src/services/api/UserController.ts（自动生成，勿手动修改）
import { request } from '@umijs/max';

/** 获取用户列表 POST /api/v1/user/list */
export async function listUser(
  body: API.ListUserReq,
  options?: { [key: string]: any },
) {
  return request<API.ListUserResp>('/api/v1/user/list', {
    method: 'POST',
    data: body,
    ...(options || {}),
  });
}
```

---

## 4. 在页面中使用

```typescript
import { listUser, createUser, updateUser } from '@/services/api/UserController';
import type { API } from '@/services/api/typings';
```

---

## 5. 已有项目检查清单

```
□ scripts/openapi.js 存在且使用 @umijs/openapi 的 generateService
□ package.json 中有 "openapi": "node scripts/openapi.js" script
□ config/config.ts 中没有 openAPI 字段（避免兼容性问题）
□ openapi.json 存在（由后端生成）— 新规范：docs/backend-api/{entry}-api.json，旧项目：docs/openapi.json
□ src/services/api/ 由 openapi 生成（非手写）
```

---

## 常见问题

### Q1: 生成的类型和后端不匹配？

检查后端 openapi.json 是否最新：
```bash
# 新规范
git log --oneline docs/backend-api/
# 旧项目
git log --oneline docs/openapi.json
```
时间不对则请求后端重新生成。

### Q2: 如何传递自定义请求头？

```typescript
await listUser(params, {
  headers: { 'X-Custom-Header': 'value' },
  timeout: 10000,
});
```

### Q3: 需要封装特定业务逻辑怎么办？

在页面目录下创建 `service.ts`，不要修改生成的文件：

```typescript
// src/pages/User/service.ts
import { listUser } from '@/services/api/UserController';

// 封装：获取用户下拉选项
export async function fetchUserOptions(departmentId: number) {
  const res = await listUser({ departmentId, pageSize: 999 });
  return res.list.map(u => ({ label: u.name, value: u.id }));
}
```

### Q4: 前端如何知道后端 API 变了？

```bash
# 重新生成后对比变更
npm run openapi
git diff src/services/
```
