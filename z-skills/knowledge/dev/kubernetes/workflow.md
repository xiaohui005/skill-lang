# Kubernetes 部署工作流

K8s 部署任务的标准 4 步流程。

**前提**：已完成 SRE 共性前置步骤（参 `../sre/prerequisites.md`）。

## § K8s 部署分支

### 第一步：确认部署需求

| 需求 | 资源类型 | 跳到 |
|---|---|---|
| 基础部署 | Deployment + Service | `operations.md` Deployment / Service 段 |
| 外部访问 | + Ingress | `operations.md` Ingress 段 |
| 配置管理 | ConfigMap / Secret | `operations.md` ConfigMap 和 Secret 段 |
| 自动伸缩 | HPA / VPA | `autoscaling.md` |
| 多集群 | Karmada / kubectl context | `multicluster.md` |
| 备份恢复 | Velero | `backup.md` |

### 第二步：选择部署策略（已在规划提案中确定）

| 策略 | 适用场景 | 回滚时间 | 资源开销 |
|---|---|---|---|
| **滚动更新** | 常规更新、无状态服务 | 1-5 分钟 | 1x |
| **蓝绿部署** | 重要发布、需秒级回滚 | < 10 秒 | 2x |
| **金丝雀发布** | 高风险变更、新功能验证 | < 30 秒 | 1.1x |
| **Recreate** | 非生产环境、强一致性需求 | N/A | 1x |

详细策略对比 + L1-L4 回滚分级见 `../sre/rollback-strategies.md`。

### 第三步：编写 K8s manifests

读取 `operations.md` 获取配置模板。必须包含：

- 资源限制（`requests` + `limits`，基于实际监控数据设置）— 红线 #1
- 健康检查（`livenessProbe` + `readinessProbe`；`initialDelaySeconds` 取**冷启动 P95 × 1.5** — 红线 #2 + #3）
- Pod 中断预算（PDB，保证最小可用副本数）— 红线 #4
- 安全上下文（非 root、只读文件系统）— 红线 #5（Docker 红线 #2 联动）
- Secret 用 SealedSecret / external-secrets — 红线 #6（流程红线 #11 联动）

### 第四步：验证 + dry-run（流程红线 #10）

- `kubectl apply --dry-run=client -f .` 语法验证
- `helm template` 或 `helm diff`（如用 helm）
- 部署后 Pod 全部 Ready
- Service 可正常访问

### 第五步：反方视角自检 + 交付

跨分支统一反方视角四问见 `../sre/anti-views.md`。K8s 场景重点：

- 回滚四问：`kubectl rollout undo --dry-run` 已验证？helm history 含 N-1 release？
- 影响半径四问：blast_radius 单 deployment / 单 namespace / 跨 namespace？

---

## § Lite 模式（K8s）

适用：用户明文 `--lite` 或「这是小改动」。详细规则见 `../sre/red-lines.md`（红线 #6）与 `../sre/prerequisites.md`。

K8s 场景的 Lite 边界：
- 仅改 image tag（v1.2.3 → v1.2.4）
- 仅改 replica 数值（3 → 5）
- 仅改 resources.limits 数值（不改单位）
- 仅改 ConfigMap 非敏感键值

**越界**（中断升级到完整流程）：
- 改 deployment strategy（rolling vs recreate vs blue-green vs canary）
- 改 alert rule expr / receivers
- 改 IAM / RBAC / NetworkPolicy
- 改 secret / configmap 的 production 值
- 改 PDB / HPA 策略

## 工作流红线交叉

| 步骤 | 触发的红线检查 |
|---|---|
| 第三步编写 | red-lines.md #1-#6 |
| 第四步验证 | ../sre/red-lines.md #10（dry-run 必须）|
| 第五步自检 | ../sre/anti-views.md 四问 + ../sre/red-lines.md #7 #9 |

## Critical 上报触发（K8s 场景）

跨技术栈 Critical 触发清单见 `../sre/critical-escalation.md`。K8s 场景特殊触发：

- 改 service selector 标签 → 流量切向（Critical #1）
- `kubectl delete deployment/service/namespace/pvc` → 删除资源（Critical #4）
- 改 RBAC role / ServiceAccount → IAM 变更（Critical #3）
- DDL 在 Job/CronJob 中跑 → 数据库迁移（Critical #2）
