# Vue 3 前端基础架构与配置

> 覆盖 C 端高交互应用（形态 A）与中后台管理系统（形态 B）的典型目录结构、核心技术矩阵、Vite 分包策略与环境变量约定。实际目录别名、断点与工具版本以目标仓库 `AGENTS.md` / `CLAUDE.md` / `package.json` 为准。

## 双形态工程结构对比

### 1. 形态 A：C 端 / 高交互应用（FSD 或领域分层单仓）

```text
frontend-client/
├── src/
│   ├── app/          # 应用装配、全局布局（layouts/）、路由（router/）、会话生命周期
│   ├── pages/        # 路由级页面，仅作轻量组合层，不直接堆砌底层请求细节
│   ├── features/     # 可交付业务特性与交互流程（trading / checkout / auth / profile...）
│   ├── entities/     # 按业务名词组织领域资产：model/、api/、queries/
│   ├── shared/       # 跨业务基础设施：api/、realtime/、query/、charts/、i18n/、analytics/、theme/、directives/、ui/
│   ├── store/        # 应用级会话与高频实时流投影 Pinia Store
│   └── mocks/        # MSW Handler、模拟数据与本地调试传输
├── e2e/              # Playwright E2E 测试与专项配置
├── scripts/          # 构建体积分析、PWA 清单、i18n 同步脚本等
├── components.json   # shadcn-vue 配置（如 ui 别名指向 @/shared/ui）
└── vite.config.ts    # Vite + Vitest + 分包策略 + 压缩/分析插件
```

### 2. 形态 B：中后台管理系统（Monorepo + Vben / Antdv Next / Element Plus）

```text
frontend-admin/
├── apps/
│   └── web-admin/            # 核心管理端应用（如 Vben web-antdv-next / web-ele，路径别名 #/* -> ./src/*）
│       ├── src/api/          # 按业务域划分的接口与共享 request 客户端（request.ts）
│       ├── src/views/        # 业务页面视图（dashboard / system / trade / member...）
│       ├── src/adapter/      # UI 组件库与表单/表格适配器
│       ├── src/layouts/      # 后台框架布局、侧边栏与多标签页壳
│       ├── src/locales/      # 后台多语言词条
│       ├── src/router/       # 动态路由装配与 RBAC 权限守卫
│       └── src/store/        # 认证、权限与少量业务全局 Store
├── packages/                 # 跨应用共享包：access / common-ui / request / stores / styles / utils...
├── internal/                 # 内部工程配置：lint-configs / vite-config / tailwind-config / tsconfig
├── pnpm-workspace.yaml       # catalog 统一依赖版本管理
├── turbo.json                # Turborepo 任务编排与构建缓存
└── vitest.*.config.ts        # 单元测试配置（可按核心域拆分）
```

## 核心技术选型矩阵

| 能力域 | 形态 A（C 端 / 高交互应用） | 形态 B（中后台管理系统） |
|---|---|---|
| 核心框架 | Vue 3（`<script setup lang="ts">`）、TypeScript、Vite | Vue 3、TypeScript、Vite、`pnpm` workspace + Turborepo |
| UI 与样式 | Tailwind CSS、`shadcn-vue` / Headless UI（`reka-ui`）、图标库（如 `@lucide/vue`） | Ant Design Vue（`antdv-next`）/ Element Plus / `@vben/common-ui` + Tailwind CSS |
| 路由与状态 | `vue-router`、`pinia`、`@tanstack/vue-query`（服务端状态缓存） | `vue-router`（动态权限路由）、`pinia`、统一权限与会话 Store |
| HTTP 与实时流 | `axios`（唯一实例 + 单飞刷新）、`centrifuge` / 原生 WebSocket / SSE 封装 | 统一请求客户端（Axios 封装、加解密、Blob 错误解包、401 单飞拦截） |
| 数值与图表 | `decimal.js` / `big.js`、`lossless-json`、`echarts` + `vue-echarts`（按需注册） | `dayjs`、`echarts`、高性能表格（如 `vxe-table`）与 Schema 动态表单 |
| 国际化与可观测 | `vue-i18n`、PostHog / GA / Sentry（契约白名单脱敏上报） | `vue-i18n`、`@intlify/unplugin-vue-i18n` |
| 代码规范与测试 | Oxc（`oxfmt` + `oxlint`）或 ESLint/Prettier/Biome、`vitest`、`@playwright/test` | 统一 Lint 脚手架（如 `vsh lint`）、循环依赖/依赖检查、`cspell`、`vitest`、`playwright` |

## Vite 分包与首屏防膨胀策略

在高频交互或重可视化场景中，应在 `vite.config.ts` 中通过 Rollup `manualChunks` / Rolldown `codeSplitting` 精细控制拆包，核心规则如下：

1. **禁止跨组递归吸收**：若使用 Rolldown `codeSplitting`，设置 `includeDependenciesRecursively: false`，仅按显式匹配的模块路径归组，防止业务重依赖反向污染公共分包。
2. **显式拆分核心 Vendor 组**：
   - `vendor-vue`：`vue`、`@vue/*`、`vue-router`、`pinia`、`vue-i18n`、`@intlify/*`、`@vueuse/*` 等高频框架基础依赖。
   - `vendor-ui` / `vendor-motion`：无头组件底层（如 `reka-ui`）或动效库（如 `motion-v`）按需单独归组。
   - `vendor`：其余通用 `node_modules`，但**显式排除重型图表与富文本库**（如 `echarts`、`zrender`、`vue-echarts`、`monaco-editor`）。
3. **ECharts 按实际入口按需拆包**：
   - 底层基础画布组件仅从 `echarts/core` 引入 `CanvasRenderer` 并封装自适应容器（`autoresize`）。
   - 首页迷你折线图/轻量仪表仅按需 `use([GridComponent, LineChart])`。
   - 详情页复杂图表（K 线 `CandlestickChart`、散点、标注线 `MarkLineComponent`、交互提示 `TooltipComponent`）仅在对应异步路由组件内注册，严禁导入全量 `echarts` 或把重型图表组件挂载到首页公共路径。
4. **产物体积验证**：生产构建建议开启 gzip/brotli 压缩，并通过体积分析命令（如 `pnpm build:analyze` 或 `rollup-plugin-visualizer`）检查各 chunk 占比，确保重型图表未进入首屏主 chunk。

## 环境变量约定

> 严禁读取、修改或提交 `.env.local`、`.env.development`、`.env.production` 等本地与生产环境文件；新增环境变量必须在 `.env.example` 中记录名称、默认值与用途。

| 类别 | 典型变量名 | 用途与安全边界 |
|---|---|---|
| API 基址 | `VITE_API_BASE_URL` / `VITE_BASE_URL` | 前端 HTTP 基址或默认前缀；生产环境可按域名策略派生 |
| 开发代理目标 | `VITE_API_PROXY_TARGET` | 仅 `vite dev` 本地 `server.proxy` 使用（如转发 `/app-api` 或 `/admin-api`），不进入生产构建 |
| 实时流地址 | `VITE_WS_URL` / `VITE_CENTRIFUGO_URL` | 实时服务地址；留空时应降级为静默关闭实时订阅，保证基础页面可用 |
| 国际化配置 | `VITE_I18N_SOURCE_LOCALE` 等 | 指定默认回退语言或来源标识 |
| CI / 构建专用密钥 | `I18N_CI_TOKEN`、`SENTRY_AUTH_TOKEN` | 仅在构建或 CI 脚本的 Node 进程读取，**严禁加 `VITE_` 前缀暴露到浏览器产物** |
