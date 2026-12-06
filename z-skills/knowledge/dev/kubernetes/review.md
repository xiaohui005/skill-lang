# Kubernetes Review 检查清单

K8s 变更的 review 关卡。code-reviewer 子代理按 B+ 协议自读本文件 + `red-lines.md`。

## 1. 红线合规检查

| # | 检查项 | 命令 / grep |
|---|---|---|
| R1 | 所有 container 含 `resources.requests` + `resources.limits`（CPU + Memory） | `grep -A6 'containers:' k8s/*.yaml \| grep -E 'cpu:\|memory:'` |
| R2 | 所有 container 含 `livenessProbe` + `readinessProbe` | `grep -E 'livenessProbe:\|readinessProbe:' k8s/*.yaml` |
| R3 | `livenessProbe.initialDelaySeconds` 在 spec.md 标注冷启动 P95 来源 | 人工核对 spec.md |
| R4 | 多副本 Deployment 含 PodDisruptionBudget | `grep -lE 'kind: PodDisruptionBudget' k8s/` |
| R5 | `securityContext.runAsNonRoot: true` + `runAsUser: <非0>` | `grep -E 'runAsNonRoot:\|runAsUser:' k8s/*.yaml` |
| R6 | 无明文 Secret 入 git（用 SealedSecret / external-secrets） | `grep -E 'kind: Secret$' k8s/ \| xargs grep -l 'data:'`（命中需是 SealedSecret 包装） |
| R7 | 无 `image: .*:latest`（Docker 红线 #1 K8s 落实点） | `grep -E 'image: .*:latest' k8s/*.yaml` |

## 2. 部署策略一致性

- [ ] `spec.strategy.type` 与规划提案 `deployment_strategy_choice` 一致
- [ ] 滚动更新 `maxSurge` / `maxUnavailable` 与副本数匹配
- [ ] 蓝绿 / 金丝雀场景含独立 `Service.selector.version` 切流机制

## 3. 资源量化合理性

- [ ] `requests` 基于实际监控数据（`kubectl top pod` p95），不是凭感觉
- [ ] `limits` ≥ `requests` × 2 ~ 4（避免频繁 OOMKilled）
- [ ] HPA `target.averageUtilization` 与 `requests` 配套

## 4. Probe 配置合理性

- [ ] `livenessProbe.initialDelaySeconds` ≥ 冷启动 P95 × 1.5（红线 #3）
- [ ] gRPC 服务用 `grpc_health_probe` 而非 HTTP probe
- [ ] `failureThreshold` × `periodSeconds` ≥ 30s（避免瞬时网络抖动）

## 5. 反方视角四问（K8s 场景重点）

参 `../sre/anti-views.md` 四组共 16 问。K8s 场景必答：

| 反方视角 | K8s 场景重点 |
|---|---|
| 回滚四问 | `kubectl rollout undo --dry-run` 验证；helm history 含 N-1 |
| 告警覆盖四问 | ServiceMonitor / PodMonitor 配置 alert ？|
| 影响半径四问 | blast = 单 pod / namespace / cluster ？跨 namespace 调用？|
| 可回滚性四问 | 蓝绿 / 金丝雀有 stop point？feature flag 是否可秒级切？|

## 6. 多集群 / 故障转移（如适用）

- [ ] 关键 service 跨 region 部署
- [ ] DR 集群 kubeconfig 已备
- [ ] DNS / LB 切流流程已 drill

## 7. Critical 上报触发（K8s 场景）

跨技术栈 Critical 触发清单见 `../sre/critical-escalation.md`。K8s 场景特殊：

- 改 `service.selector` 标签 → 流量切向（Critical #1）
- `kubectl delete deployment/service/namespace/pvc` → 删除资源（Critical #4）
- 改 RBAC role / ServiceAccount → IAM 变更（Critical #3）
- DDL 在 Job/CronJob 中跑 → 数据库迁移（Critical #2，需 backward compat 评估）

## 8. 危险信号

参 `../sre/danger-signals.md`。K8s 场景红区：

- "资源限制先不设，等 OOM 了再加" → 红线 #1
- "健康检查太麻烦，先跳过" → 红线 #2
- "service selector 改一下而已，不是大事" → Critical #1 流量切向
