# Kubernetes 自动伸缩（HPA / VPA）

HPA（水平伸缩）和 VPA（垂直伸缩）深度配置。

## 伸缩策略决策表

| 场景 | 推荐方案 | 原因 |
|---|---|---|
| 无状态 Web 服务 | HPA | 水平扩展，快速响应流量 |
| 有状态服务 | VPA | 避免 Pod 重建丢失状态 |
| 流量波动大 | HPA + 预热 | 快速扩容，平滑缩容 |
| 资源使用稳定 | VPA | 优化资源配置 |
| 混合场景 | HPA + VPA(UpdateMode: Off) | HPA 扩缩 + VPA 建议 |

---

## HPA 深度配置

### 多指标 HPA

```yaml
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: api-gateway-hpa
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: api-gateway
  minReplicas: 3
  maxReplicas: 20

  metrics:
  # CPU 利用率
  - type: Resource
    resource:
      name: cpu
      target:
        type: Utilization
        averageUtilization: 70

  # 内存利用率
  - type: Resource
    resource:
      name: memory
      target:
        type: Utilization
        averageUtilization: 80

  # 自定义指标：QPS
  - type: Pods
    pods:
      metric:
        name: http_requests_per_second
      target:
        type: AverageValue
        averageValue: "1000"

  # 外部指标：消息队列长度
  - type: External
    external:
      metric:
        name: rabbitmq_queue_messages
        selector:
          matchLabels:
            queue: orders
      target:
        type: AverageValue
        averageValue: "100"
```

### 伸缩行为控制

```yaml
  behavior:
    scaleDown:
      stabilizationWindowSeconds: 300  # 5分钟稳定窗口
      policies:
      - type: Percent
        value: 10              # 每次最多缩容 10%
        periodSeconds: 60
      - type: Pods
        value: 2
        periodSeconds: 60
      selectPolicy: Min        # 选择缩容最少的策略

    scaleUp:
      stabilizationWindowSeconds: 0    # 立即扩容
      policies:
      - type: Percent
        value: 100             # 每次最多扩容 100%
        periodSeconds: 15
      - type: Pods
        value: 4
        periodSeconds: 15
      selectPolicy: Max        # 选择扩容最多的策略
```

---

## VPA 配置

### 安装 VPA

```bash
git clone https://github.com/kubernetes/autoscaler.git
cd autoscaler/vertical-pod-autoscaler
./hack/vpa-up.sh
```

### VPA 配置示例

```yaml
apiVersion: autoscaling.k8s.io/v1
kind: VerticalPodAutoscaler
metadata:
  name: api-gateway-vpa
spec:
  targetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: api-gateway

  updatePolicy:
    updateMode: "Auto"  # Auto/Recreate/Initial/Off

  resourcePolicy:
    containerPolicies:
    - containerName: api-gateway
      minAllowed:
        cpu: "100m"
        memory: "128Mi"
      maxAllowed:
        cpu: "2"
        memory: "4Gi"
      controlledResources: ["cpu", "memory"]
```

### VPA 更新模式

| 模式 | 说明 | 适用场景 |
|---|---|---|
| Off | 仅提供建议，不自动更新 | 与 HPA 配合使用 |
| Initial | 仅在 Pod 创建时设置 | 避免运行时重启 |
| Recreate | 重建 Pod 来更新资源 | 可接受短暂中断 |
| Auto | 自动选择最佳方式 | 一般场景 |

---

## HPA + VPA 配合使用

```yaml
# HPA 负责水平伸缩
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: api-gateway-hpa
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: api-gateway
  minReplicas: 3
  maxReplicas: 10
  metrics:
  - type: Resource
    resource:
      name: cpu
      target:
        type: Utilization
        averageUtilization: 70
---
# VPA 仅提供建议（不自动更新）
apiVersion: autoscaling.k8s.io/v1
kind: VerticalPodAutoscaler
metadata:
  name: api-gateway-vpa
spec:
  targetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: api-gateway
  updatePolicy:
    updateMode: "Off"  # 关键：不自动更新
```

---

## 常用命令

```bash
# 查看 HPA 状态
kubectl get hpa -n production
kubectl describe hpa api-gateway-hpa -n production

# 查看 VPA 建议
kubectl describe vpa api-gateway-vpa -n production

# 查看指标
kubectl top pods -n production
kubectl top nodes
```

## 与监控集成

HPA 自定义 metric 依赖 `metrics-server` + `prometheus-adapter`，监控盲点核查详见 `../sre/monitoring-check.md`。
