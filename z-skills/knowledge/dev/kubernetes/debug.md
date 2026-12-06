# Kubernetes Debug 指南

K8s Pod / Service / 网络 / 资源问题排查。

常见问题排查段 + SKILL.md `## § 故障处理分支` K8s 部分。

完整故障流程方法学（影响评估 / 回滚决策 / Critical 上报）见 `../sre/incident-response.md`。

## 问题诊断决策表

| 症状 | 可能原因 | 排查命令 |
|---|---|---|
| `ImagePullBackOff` | 镜像不存在 / 权限问题 | `kubectl describe pod <pod>` |
| `CrashLoopBackOff` | 应用启动崩溃 | `kubectl logs <pod> --previous` |
| `Pending` | 资源不足 / 调度失败 | `kubectl describe pod <pod>` |
| `OOMKilled` | 内存超限 | `kubectl describe pod <pod>` 看 LastState；增加 memory limits |
| `Evicted` | 节点资源压力 | `kubectl get events` |
| `Init:0/N` | initContainer 卡住 | `kubectl logs <pod> -c <init-container>` |
| Service 不通 | selector 不匹配 / endpoints 空 | `kubectl get endpoints <svc>` |
| Ingress 404 | host / path 不匹配 | `kubectl describe ingress <name>` |
| HPA 不扩 | metrics-server 异常 / target 错 | `kubectl describe hpa` 看 events |

---

## 基础诊断命令

```bash
# Pod 状态
kubectl get pods -n <ns>
kubectl get pods -A --field-selector=status.phase!=Running

# Pod 详情（事件 + 容器状态 + last termination）
kubectl describe pod <pod> -n <ns>

# 日志
kubectl logs <pod> -n <ns>
kubectl logs <pod> -n <ns> --previous              # 重启前的日志
kubectl logs <pod> -n <ns> -c <container>          # 多容器
kubectl logs -l app=<label> -n <ns> --tail=100     # 标签筛选

# 事件
kubectl get events -n <ns> --sort-by='.lastTimestamp'
kubectl get events -n <ns> --field-selector type=Warning
```

---

## 进入容器调试

```bash
# 进入运行中容器
kubectl exec -it <pod> -n <ns> -- /bin/sh

# 临时调试容器（同 Pod network）
kubectl debug <pod> -it --image=busybox -n <ns>
kubectl debug <pod> -it --image=nicolaka/netshoot -n <ns>     # 含网络工具

# 用 busybox 起 debug pod
kubectl run debug --image=busybox -it --rm -- /bin/sh
```

---

## 网络诊断

```bash
# Service / Endpoints
kubectl get svc <name> -n <ns>
kubectl get endpoints <name> -n <ns>               # 关键：endpoints 空 = selector 不匹配 pod

# 端口转发本地访问
kubectl port-forward svc/<name> 8080:80 -n <ns>

# 容器内网络测试
kubectl exec -it <pod> -n <ns> -- nslookup <service>.<ns>.svc.cluster.local
kubectl exec -it <pod> -n <ns> -- curl -v http://<service>.<ns>.svc.cluster.local

# Network Policy 排查
kubectl describe networkpolicy <name> -n <ns>
```

---

## 资源问题排查

```bash
# 资源使用
kubectl top pods -n <ns>
kubectl top pods -A --sort-by=memory
kubectl top nodes

# 节点资源 / 事件
kubectl describe node <node>
kubectl get events --field-selector source=cluster-autoscaler

# OOMKilled 详情
kubectl describe pod <pod> -n <ns> | grep -A5 'Last State'
```

---

## 滚动更新 / 回滚

```bash
# 状态
kubectl rollout status deployment/<name> -n <ns>

# 历史
kubectl rollout history deployment/<name> -n <ns>
kubectl rollout history deployment/<name> --revision=2 -n <ns>

# 回滚（详见 ../sre/rollback-drill.md）
kubectl rollout undo deployment/<name> -n <ns>
kubectl rollout undo deployment/<name> --to-revision=2 -n <ns>

# 暂停 / 恢复（金丝雀阶段控制）
kubectl rollout pause deployment/<name> -n <ns>
kubectl rollout resume deployment/<name> -n <ns>
```

---

## HPA / VPA 调试

```bash
# HPA 状态（关键看 metrics 和 conditions）
kubectl describe hpa <name> -n <ns>

# 自定义 metric 不生效
kubectl get apiservice v1beta1.custom.metrics.k8s.io
kubectl logs -n kube-system -l app=metrics-server

# VPA 建议
kubectl describe vpa <name> -n <ns>
```

详细配置见 `autoscaling.md`。

---

## 故障流程衔接

K8s 排查命令属于本文件；故障流程方法学（影响评估 / 立即回滚决策 / Critical 上报 / RCA）见 `../sre/incident-response.md`。

```mermaid
flowchart LR
    A[故障发生] --> B[本文件：定位症状]
    B --> C[../sre/incident-response.md：影响评估]
    C --> D[../sre/rollback-strategies.md：选 L1/L2/L3/L4]
    D --> E[../sre/anti-views.md：反方视角四问]
```
