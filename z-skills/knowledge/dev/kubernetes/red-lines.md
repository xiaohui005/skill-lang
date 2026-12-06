# Kubernetes 红线

K8s 编排层硬约束。违反阻断 commit。跨技术栈流程红线见 `../sre/red-lines.md`。

| # | 规则 | 强度 | 违反后果 | 适用场景 |
|---|---|---|---|---|
| 1 | 资源限制不允许不设 → 必须有 `requests` + `limits`（CPU + Memory 双填）| 🔴 硬约束 | 单 pod 吃光 node 资源 | 任何 Deployment / StatefulSet / DaemonSet container |
| 2 | 健康检查不允许跳过 → 必须 `liveness` + `readiness` probe；慢启动应用加 `startup` probe | 🔴 硬约束 | K8s 无法判断 pod 健康度，故障无法自愈 | 任何长驻 container |
| 3 | `livenessProbe.initialDelaySeconds` 取**冷启动 P95 × 1.5** — 不是凭感觉给一个数 | 🔴 硬约束 | probe 误杀 / 启动期反复重启 | 设置 livenessProbe 时 |
| 4 | Pod 中断预算 PDB 必须配置（`minAvailable` 或 `maxUnavailable`）| 🟡 决策建议 | node 维护时全部 pod 同时下线 | 多副本生产服务 |
| 5 | `securityContext.runAsNonRoot: true` + `runAsUser: <非0>` | 🔴 硬约束 | 跨 dev/docker red-lines.md #2 K8s 落实点 | 任何 Pod / Container 安全上下文 |
| 6 | Secret 不允许用 `Opaque` 明文形式提交 git | 🔴 硬约束 | 见 `../sre/red-lines.md` #11；K8s 落实手段：SealedSecret / external-secrets / Vault | 所有 K8s Secret 资源 |

## 强度说明

- 🔴 硬约束：违反阻断 commit / PR；reviewer 必报 Critical
- 🟡 决策建议：违反需在 spec.md 写明 reasoning（≥ 50 字）
- 🟢 模式参考：可视项目情况采用

## 红线交叉

| 红线 | 与其他知识库交叉 |
|---|---|
| #1 资源限制 | 与 `./autoscaling.md` HPA `target.averageUtilization` 共同决定 pod 数 |
| #2 健康检查 | 与 `../docker/operations.md` HEALTHCHECK 重复 — K8s probe 优先 |
| #5 runAsNonRoot | 与 `../docker/red-lines.md` #2 联动 — Docker `USER` + K8s securityContext 双重保险 |
| #6 Secret 管理 | 与 `../sre/red-lines.md` #11 同源 |

## 反例

```yaml
# ❌ 红线 #1 违反（无 limits）
containers:
- name: app
  image: app:v1.0.0
  # 无 resources 段

# ❌ 红线 #2 违反（无 probe）
containers:
- name: app
  image: app:v1.0.0
  resources: { ... }
  # 无 livenessProbe / readinessProbe

# ❌ 红线 #3 违反（凭感觉给 5 秒）
livenessProbe:
  initialDelaySeconds: 5    # 应基于冷启动 P95 × 1.5

# ❌ 红线 #5 违反
spec:
  containers:
  - name: app
    securityContext:
      runAsUser: 0            # 0 = root

# ❌ 红线 #6 违反（明文 Secret 入 git）
apiVersion: v1
kind: Secret
data:
  password: cGFzc3dvcmQxMjM=   # base64 不算保护

# ✅ 正确
spec:
  securityContext:
    runAsNonRoot: true
    runAsUser: 1000
  containers:
  - name: app
    image: app:v1.2.3
    resources:
      requests: { cpu: 200m, memory: 256Mi }
      limits: { cpu: 500m, memory: 512Mi }
    livenessProbe:
      httpGet: { path: /health, port: 8888 }
      initialDelaySeconds: 30   # = 冷启动 P95 (20s) × 1.5
      periodSeconds: 10
    readinessProbe:
      httpGet: { path: /health, port: 8888 }
      initialDelaySeconds: 10
      periodSeconds: 5
```
