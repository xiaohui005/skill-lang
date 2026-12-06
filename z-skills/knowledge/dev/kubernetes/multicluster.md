# Kubernetes 多集群管理

多集群部署、流量管理和故障转移。

## 多集群策略决策表

| 场景 | 推荐方案 | 工具 |
|---|---|---|
| 多区域容灾 | 主备集群 | Velero + DNS 切换 |
| 全球部署 | 联邦集群 | Kubefed / Karmada |
| 混合云 | 统一管理 | Rancher / Lens |
| 开发/生产隔离 | 独立集群 | kubectl context |

---

## kubectl 多集群管理

### 配置多个 context

```bash
# 查看所有 context
kubectl config get-contexts

# 切换 context
kubectl config use-context production

# 指定 context 执行命令
kubectl --context=staging get pods

# 合并 kubeconfig
KUBECONFIG=~/.kube/config:~/.kube/staging-config kubectl config view --flatten > ~/.kube/merged
```

### 别名简化

```bash
# ~/.bashrc 或 ~/.zshrc
alias kprod='kubectl --context=production'
alias kstag='kubectl --context=staging'
alias kdev='kubectl --context=development'
```

---

## Karmada 多集群联邦

### 安装

```bash
# 安装 karmadactl
curl -s https://raw.githubusercontent.com/karmada-io/karmada/master/hack/install-cli.sh | bash

# 初始化控制面
karmadactl init
```

### 注册成员集群

```bash
karmadactl join member1 --kubeconfig=/path/to/member1.kubeconfig
karmadactl join member2 --kubeconfig=/path/to/member2.kubeconfig
```

### 跨集群部署（PropagationPolicy）

```yaml
apiVersion: policy.karmada.io/v1alpha1
kind: PropagationPolicy
metadata:
  name: api-gateway-propagation
spec:
  resourceSelectors:
    - apiVersion: apps/v1
      kind: Deployment
      name: api-gateway
  placement:
    clusterAffinity:
      clusterNames:
        - member1
        - member2
    replicaScheduling:
      replicaDivisionPreference: Weighted
      replicaSchedulingType: Divided
      weightPreference:
        staticWeightList:
          - targetCluster:
              clusterNames:
                - member1
            weight: 2
          - targetCluster:
              clusterNames:
                - member2
            weight: 1
```

---

## 跨集群服务发现

### 使用 ServiceExport / ServiceImport

```yaml
# 在源集群导出服务
apiVersion: multicluster.x-k8s.io/v1alpha1
kind: ServiceExport
metadata:
  name: api-gateway
  namespace: production
---
# 在目标集群导入服务
apiVersion: multicluster.x-k8s.io/v1alpha1
kind: ServiceImport
metadata:
  name: api-gateway
  namespace: production
spec:
  type: ClusterSetIP
  ports:
  - port: 80
    protocol: TCP
```

---

## 常用命令

```bash
# 查看集群成员
karmadactl get clusters

# 查看跨集群资源
karmadactl get deployment api-gateway

# 故障转移（标记集群不可调度）
karmadactl cordon member1
```

## 与红线 / Critical 交叉

- 跨集群流量切换（DNS 改 / LB 切换）触发 Critical #1
- 跨集群部署变更影响半径（red-lines #9）扩大到多集群
- DR 集群切换前必须 drill 通过（红线 #7）
