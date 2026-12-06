# Kubernetes 操作模板

K8s 资源 YAML 模板 + 常用 kubectl 命令。
> **职责边界**：K8s 资源配置（Deployment / Service / Ingress / ConfigMap / Secret / 安全策略 / Kustomize）
> **不包含**：Docker 构建（见 `../docker/`）、CI/CD（见 `../gitlab-ci/`）、HPA/VPA 深度（见 `autoscaling.md`）、Velero 备份（见 `backup.md`）、多集群（见 `multicluster.md`）

## Deployment 配置

### API Gateway（完整示例）

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: api-gateway
  namespace: production
  labels:
    app: api-gateway
    version: v1
spec:
  replicas: 3
  selector:
    matchLabels:
      app: api-gateway
  strategy:
    type: RollingUpdate
    rollingUpdate:
      maxSurge: 1
      maxUnavailable: 0
  template:
    metadata:
      labels:
        app: api-gateway
        version: v1
      annotations:
        prometheus.io/scrape: "true"
        prometheus.io/port: "8888"
        prometheus.io/path: "/metrics"
    spec:
      securityContext:
        runAsNonRoot: true
        runAsUser: 1000
        fsGroup: 1000

      terminationGracePeriodSeconds: 30

      containers:
      - name: api-gateway
        image: registry/api-gateway:v1.2.3      # 红线 docker #1：禁 latest
        imagePullPolicy: IfNotPresent
        ports:
        - containerPort: 8888
          name: http
        - containerPort: 9090
          name: metrics

        # 资源限制 — 红线 #1
        resources:
          requests:
            cpu: "200m"
            memory: "256Mi"
          limits:
            cpu: "500m"
            memory: "512Mi"

        # 存活探针 — 红线 #2
        livenessProbe:
          httpGet:
            path: /health
            port: 8888
          initialDelaySeconds: 30   # 红线 #3：冷启动 P95 × 1.5
          periodSeconds: 10
          timeoutSeconds: 5
          failureThreshold: 3

        # 就绪探针 — 红线 #2
        readinessProbe:
          httpGet:
            path: /health
            port: 8888
          initialDelaySeconds: 10
          periodSeconds: 5
          timeoutSeconds: 3
          successThreshold: 1

        # 启动探针（慢启动应用）
        startupProbe:
          httpGet:
            path: /health
            port: 8888
          failureThreshold: 30
          periodSeconds: 10

        env:
        - name: POD_NAME
          valueFrom:
            fieldRef:
              fieldPath: metadata.name
        - name: DB_HOST
          valueFrom:
            secretKeyRef:
              name: db-secrets
              key: host

        volumeMounts:
        - name: config
          mountPath: /app/etc
          readOnly: true

      volumes:
      - name: config
        configMap:
          name: api-gateway-config
```

### RPC 服务（gRPC / Headless Service）

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: user-rpc
  namespace: production
spec:
  replicas: 2
  selector:
    matchLabels:
      app: user-rpc
  template:
    metadata:
      labels:
        app: user-rpc
    spec:
      securityContext:
        runAsNonRoot: true
        runAsUser: 1000
      containers:
      - name: user-rpc
        image: registry/user-rpc:v1.0.0
        ports:
        - containerPort: 9000
          name: grpc
        resources:
          requests: { cpu: 100m, memory: 128Mi }
          limits: { cpu: 300m, memory: 256Mi }
        livenessProbe:
          exec:
            command:
            - /bin/grpc_health_probe
            - -addr=:9000
          initialDelaySeconds: 15
          periodSeconds: 10
        readinessProbe:
          exec:
            command:
            - /bin/grpc_health_probe
            - -addr=:9000
          initialDelaySeconds: 5
          periodSeconds: 5
---
apiVersion: v1
kind: Service
metadata:
  name: user-rpc
  namespace: production
spec:
  selector:
    app: user-rpc
  ports:
  - port: 9000
    targetPort: 9000
  clusterIP: None    # Headless Service for gRPC
```

---

## Service 配置

### ClusterIP（内部访问）

```yaml
apiVersion: v1
kind: Service
metadata:
  name: api-gateway
  namespace: production
spec:
  type: ClusterIP
  selector:
    app: api-gateway
  ports:
  - port: 80
    targetPort: 8888
    name: http
```

### NodePort（外部访问，开发/测试）

```yaml
apiVersion: v1
kind: Service
metadata:
  name: api-gateway-nodeport
spec:
  type: NodePort
  selector:
    app: api-gateway
  ports:
  - port: 80
    targetPort: 8888
    nodePort: 30080
```

### LoadBalancer（云平台）

```yaml
apiVersion: v1
kind: Service
metadata:
  name: api-gateway-lb
  annotations:
    service.beta.kubernetes.io/aws-load-balancer-type: nlb
    service.beta.kubernetes.io/alibaba-cloud-loadbalancer-spec: slb.s2.small
spec:
  type: LoadBalancer
  selector:
    app: api-gateway
  ports:
  - port: 80
    targetPort: 8888
```

---

## Ingress 配置

### HTTPS + 自动证书（cert-manager）

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: api-ingress
  namespace: production
  annotations:
    cert-manager.io/cluster-issuer: "letsencrypt-prod"
    nginx.ingress.kubernetes.io/ssl-redirect: "true"
    nginx.ingress.kubernetes.io/proxy-body-size: "50m"
    nginx.ingress.kubernetes.io/proxy-read-timeout: "60"
spec:
  ingressClassName: nginx
  tls:
  - hosts:
    - api.example.com
    - admin.example.com
    secretName: api-tls
  rules:
  - host: api.example.com
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: api-gateway
            port:
              number: 80
```

### 路径路由 + rewrite

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: path-ingress
  annotations:
    nginx.ingress.kubernetes.io/rewrite-target: /$2
spec:
  ingressClassName: nginx
  rules:
  - host: example.com
    http:
      paths:
      - path: /api(/|$)(.*)
        pathType: Prefix
        backend:
          service:
            name: api-gateway
            port: { number: 80 }
      - path: /admin(/|$)(.*)
        pathType: Prefix
        backend:
          service:
            name: admin-portal
            port: { number: 80 }
```

---

## ConfigMap 和 Secret

### ConfigMap

```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: api-gateway-config
  namespace: production
data:
  # 文件形式
  api.yaml: |
    Name: api-gateway
    Host: 0.0.0.0
    Port: 8888
    Log:
      Mode: console
      Level: info

  # 键值形式
  redis-host: "redis-master.production.svc.cluster.local:6379"
  log-level: "info"
```

### Secret（开发/测试 — 生产用 SealedSecret）

```yaml
apiVersion: v1
kind: Secret
metadata:
  name: db-secrets
  namespace: production
type: Opaque
stringData:
  host: "mysql.production.svc.cluster.local"
  username: "app"
  password: "secure-password"
```

### SealedSecret（GitOps 安全 — 红线 #6 / 流程红线 #11）

```bash
# 加密 Secret
kubeseal --format yaml < secret.yaml > sealed-secret.yaml

# 部署加密后的 Secret（明文 Secret 不入 git）
kubectl apply -f sealed-secret.yaml
```

---

## Pod 中断预算（PDB）

```yaml
apiVersion: policy/v1
kind: PodDisruptionBudget
metadata:
  name: api-gateway-pdb
  namespace: production
spec:
  minAvailable: 2    # 最少保持 2 个 Pod
  # 或使用 maxUnavailable: 1
  selector:
    matchLabels:
      app: api-gateway
```

---

## Network Policy

```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: api-gateway-policy
  namespace: production
spec:
  podSelector:
    matchLabels:
      app: api-gateway
  policyTypes:
  - Ingress
  - Egress

  ingress:
  - from:
    - namespaceSelector:
        matchLabels:
          name: ingress-nginx
    - namespaceSelector:
        matchLabels:
          name: monitoring
    ports:
    - protocol: TCP
      port: 8888
    - protocol: TCP
      port: 9090

  egress:
  - to:
    - podSelector:
        matchLabels:
          app: user-rpc
    ports:
    - protocol: TCP
      port: 9000
  - to:
    - namespaceSelector:
        matchLabels:
          name: database
    ports:
    - protocol: TCP
      port: 3306
  # DNS
  - to:
    - namespaceSelector: {}
    ports:
    - protocol: UDP
      port: 53
```

---

## 安全配置

### Pod Security Context（红线 #5）

```yaml
spec:
  securityContext:
    runAsNonRoot: true
    runAsUser: 1000
    runAsGroup: 1000
    fsGroup: 1000
    seccompProfile:
      type: RuntimeDefault
  containers:
  - name: app
    securityContext:
      allowPrivilegeEscalation: false
      readOnlyRootFilesystem: true
      capabilities:
        drop:
        - ALL
```

### Resource Quota（namespace 级）

```yaml
apiVersion: v1
kind: ResourceQuota
metadata:
  name: production-quota
  namespace: production
spec:
  hard:
    requests.cpu: "20"
    requests.memory: "40Gi"
    limits.cpu: "40"
    limits.memory: "80Gi"
    pods: "50"
    services: "10"
```

### Limit Range（默认资源 + 边界）

```yaml
apiVersion: v1
kind: LimitRange
metadata:
  name: default-limits
  namespace: production
spec:
  limits:
  - type: Container
    default:
      cpu: "500m"
      memory: "512Mi"
    defaultRequest:
      cpu: "100m"
      memory: "128Mi"
    max:
      cpu: "2"
      memory: "4Gi"
    min:
      cpu: "50m"
      memory: "64Mi"
```

---

## Kustomize 多环境配置

### 目录结构

```
k8s/
├── base/
│   ├── kustomization.yaml
│   ├── deployment.yaml
│   ├── service.yaml
│   └── configmap.yaml
├── overlays/
│   ├── dev/
│   │   ├── kustomization.yaml
│   │   └── patches.yaml
│   ├── staging/
│   │   └── kustomization.yaml
│   └── production/
│       ├── kustomization.yaml
│       ├── hpa.yaml
│       └── pdb.yaml
```

### base/kustomization.yaml

```yaml
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization

resources:
- deployment.yaml
- service.yaml

configMapGenerator:
- name: app-config
  literals:
  - LOG_LEVEL=info

commonLabels:
  app.kubernetes.io/name: api-gateway
  app.kubernetes.io/managed-by: kustomize
```

### production/kustomization.yaml

```yaml
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization

resources:
- ../../base
- hpa.yaml
- pdb.yaml

namespace: production

replicas:
- name: api-gateway
  count: 5

images:
- name: registry/api-gateway
  newTag: v1.2.3

configMapGenerator:
- name: app-config
  behavior: merge
  literals:
  - LOG_LEVEL=error
```

---

## 常用命令

```bash
# 查看资源
kubectl get pods -n production
kubectl get svc -n production
kubectl get ingress -n production
kubectl get hpa -n production

# 查看详情
kubectl describe pod <pod> -n production
kubectl describe deployment <deploy> -n production

# 日志
kubectl logs -f <pod> -n production
kubectl logs <pod> -n production --previous
kubectl logs -l app=api-gateway -n production --tail=100

# 进入容器
kubectl exec -it <pod> -n production -- /bin/sh

# 端口转发
kubectl port-forward svc/api-gateway 8888:80 -n production

# 滚动更新 / rollback drill（红线 #7）
kubectl rollout status deployment/api-gateway -n production
kubectl rollout history deployment/api-gateway -n production
kubectl rollout undo deployment/api-gateway -n production
kubectl rollout undo deployment/api-gateway --to-revision=2 -n production

# 扩缩容
kubectl scale deployment/api-gateway --replicas=5 -n production

# 应用配置（红线 #10：必须先 dry-run）
kubectl apply -k overlays/production --dry-run=client
kubectl apply -k overlays/production
kubectl apply -f deployment.yaml --dry-run=client -o yaml

# Helm
helm template <release> ./chart                                 # dry-run 1
helm diff upgrade <release> ./chart                             # dry-run 2 (helm-diff plugin)
helm upgrade --install <release> ./chart -n <ns>

# 调试
kubectl run debug --image=busybox -it --rm -- /bin/sh
kubectl debug <pod> -it --image=busybox -n production
```
