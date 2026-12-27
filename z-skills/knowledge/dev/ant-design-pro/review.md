# Ant Design Pro Review 检查清单

包含常见自我合理化与反方视角检查项；通用收口审查骨架见 `../../../skills/z-execute/SKILL.md` `§ 收口审查` 与 `../../../conventions/mechanism-gate.md`。

---

## 常见的自我合理化

| 借口 | 现实 |
|------|------|
| "tasks.md 太简单了，这几个页面我直接知道怎么做" | tasks.md 是沟通文档和 review 关卡，不是给自己看的 |
| "用户已经说清楚了，不用再澄清" | 口头描述经常缺少页面交互细节，必须确认后再写 tasks.md |
| "先编码再补 tasks.md" | 编码后的 tasks.md 是事后合理化，不是执行计划 |
| "接口参数我已经知道了，不需要重新生成 services" | 类型可能已变更，不生成就无法保证类型同步；这步成本极低 |
| "这个表单很简单，直接用 `<Form>` 就行" | ProForm 提供一致的 layout / loading / 错误处理，没有理由降级 |
| "这个列表功能简单，用 `<Table>` 更轻量" | ProTable 的分页 / 工具栏 / 搜索表单是标配，维护成本更低 |
| "用 div 写这个布局更快" | ProCard 提供标准间距和边框，不要引入自定义样式 |
| "弹窗里塞 10 个字段也行，用户还是能用" | 超过判断阈值就该用 DrawerForm，不要为了省事牺牲 UX |
| "openapi.json 昨天刚更新，肯定是最新的" | 确认成本极低，不确认的风险是整个 services 类型错误 |
| "现在没有真实后端，先手写个 interface 凑合" | 手写 interface 会让后续接手者误以为类型已同步，必须用 `API.XxxItem` 占位 |
| "res.data.list 按后端文档应该是对的" | 先读 app.tsx — 拦截器可能已解包，猜字段路径一定踩坑 |

---

## ADP 编码完成自检表

完成一个功能块编码后逐项 check：

### 组件纪律
- [ ] 列表页用 `ProTable` 而非 `<Table>`
- [ ] 表单用 ProForm 系列（ModalForm / DrawerForm / ProForm）而非 `<Form>`
- [ ] 卡片布局用 `ProCard` 而非 `<div style={...}>`
- [ ] 图表用 `@ant-design/plots` 而非 echarts / 手写 canvas

### Services 合规
- [ ] API 调用来自 `@/services/api/XxxController` 而非手写 request / axios
- [ ] 未修改 `src/services/api/` 下生成文件
- [ ] 类型用 `API.XxxItem` / `API.XxxRequest` 而非手写 interface
- [ ] 未使用 `any` 类型

### 路由与权限
- [ ] 新页面在 `config/routes.ts` 注册了路由
- [ ] 路由配置了 `access` 字段（除非 grep 临近注释确认产品决策开放，红线 #7）
- [ ] `src/access.ts` 有对应权限 key
- [ ] 无内联路由定义

### 表单陷阱
- [ ] ModalForm / DrawerForm 设置了 `destroyOnClose: true`
- [ ] 受控编辑模式无 `forceRender` + `initialValues` 联用（红线 #5）
- [ ] 编辑模式 `initialValues` 通过 record 正确传入
- [ ] 表单提交后调用 `actionRef.current?.reload()` 刷新列表

### 数据访问
- [ ] ProTable `request` 返回格式匹配 `app.tsx` 拦截器解包后的结构（详见 `response-adapter.md`）
- [ ] 无硬编码 API 路径字符串
- [ ] valueEnum 完整覆盖所有枚举值（key 类型 number vs string 与数据匹配）
- [ ] 列表页 ProTable 配置了 `rowKey`

### 代码质量与交互几何
- [ ] 无未处理的 Promise（缺 `.catch` 或 `try/catch`）
- [ ] 清理了 `console.log` 调试语句
- [ ] 涉及 `contenteditable` / 富文本 / 格式化受控输入时，已在真实 IME `compositionstart` → `compositionend` 事件流下验证不丢字、不乱光标
- [ ] 修改布局尺寸、固定列/弹层定位或主题样式后，已基于生产 `build` 产物实测关键容器计算几何（如 `getBoundingClientRect()` 无溢出或遮挡）

---

## 危险信号（在编码 / review 中察觉这些 → 立即停下）

- "我直接 import 一个 axios 来调，比走 services 快"
- "ProTable 不好用，我用普通 Table 包一下"
- "字段太多 ModalForm 也凑合"
- "权限调试不通，先把 access 删了跑通再说"
- "openapi 上次生成应该是最新的"
- "拦截器我没看，按后端文档 res.data.list 应该没错"

---

## 反方视角四问

1. **复用是否真实**：A 层声明 `will_reuse: true` 的组件，grep 是否真在改动文件 import？
2. **抽象是否落地**：B 层声明 `decision: abstract_new` 的 target，是否真实创建？
3. **字段映射是否复述**：枚举值「值 → 中文」映射是否在澄清阶段已用户确认？
4. **access 是否产品决策**：要补 / 改 access 时，是否 grep 过临近注释？是否 paste 了 grep 命令和实际输出到对话？

任一项答 No / 不确定 → 停下补齐再继续。
