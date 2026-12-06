# Kubernetes 基础信息

## 项目结构约定

```
project/
├── k8s/                    # 原生 yaml 模式
│   ├── deployment.yaml
│   ├── service.yaml
│   ├── ingress.yaml
│   ├── configmap.yaml
│   └── sealed-secret.yaml
├── helm/                   # Helm chart 模式
│   ├── Chart.yaml
│   ├── values.yaml
│   ├── values-dev.yaml
│   ├── values-staging.yaml
│   ├── values-production.yaml
│   └── templates/
└── kustomize/              # Kustomize 多环境
    ├── base/
    │   ├── kustomization.yaml
    │   ├── deployment.yaml
    │   └── service.yaml
    └── overlays/
        ├── dev/
        ├── staging/
        └── production/
```

## 核心资源类型路由

| 用途 | 资源 | 模板位置 |
|---|---|---|
| 无状态服务 | Deployment | `operations.md` Deployment 段 |
| 内部访问 | Service ClusterIP | `operations.md` Service 段 |
| 外部访问 | Service LoadBalancer / Ingress | `operations.md` Service / Ingress 段 |
| 配置注入 | ConfigMap | `operations.md` ConfigMap 段 |
| 敏感配置 | Secret + SealedSecret | `operations.md` Secret 段 + 红线 #6 |
| 自动伸缩 | HPA + VPA | `autoscaling.md` |
| 中断保护 | PodDisruptionBudget | `operations.md` PDB 段 |
| 网络隔离 | NetworkPolicy | `operations.md` Network Policy 段 |
| 资源边界 | ResourceQuota + LimitRange | `operations.md` 安全配置段 |

## 关键工具链

| 工具 | 用途 |
|---|---|
| `kubectl` | K8s 标准 CLI |
| `helm` | 模板化 + release 管理 |
| `kustomize` | 多环境 patch（K8s 内置）|
| `helm-diff` 插件 | upgrade dry-run（红线 #10 配套）|
| `argocd` | GitOps 部署 |
| `kubeseal` | SealedSecret 加密（红线 #6 配套）|
| `cert-manager` | 自动证书管理 |
| `velero` | 备份恢复（详见 `backup.md`）|
| `karmada` | 多集群联邦（详见 `multicluster.md`）|

## 红线速查（详见 `red-lines.md`）

| # | 速查 |
|---|---|
| 1 | requests + limits 必填 |
| 2 | livenessProbe + readinessProbe 必填 |
| 3 | initialDelaySeconds = 冷启动 P95 × 1.5 |
| 4 | 多副本服务 → PDB |
| 5 | runAsNonRoot: true + runAsUser: <非0> |
| 6 | 明文 Secret 不入 git → SealedSecret / external-secrets |

## 跨技术栈引用

- 镜像来源 → `../docker/`
- 监控与告警盲点核查 → `../sre/monitoring-check.md`
- CI/CD 部署流水线 → `../gitlab-ci/`
- SRE 流程方法学 → `../sre/`

## 常用学习资源

- 官方文档: https://kubernetes.io/docs/
- kubectl Cheat Sheet: https://kubernetes.io/docs/reference/kubectl/cheatsheet/
- Helm: https://helm.sh/docs/
- Kustomize: https://kubectl.docs.kubernetes.io/references/kustomize/
- Argo CD: https://argo-cd.readthedocs.io/
- CIS Kubernetes Benchmark: https://www.cisecurity.org/benchmark/kubernetes
