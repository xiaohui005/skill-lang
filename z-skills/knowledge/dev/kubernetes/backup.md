# Kubernetes 备份恢复（Velero）

使用 Velero 进行集群备份和灾难恢复。

## 备份策略决策表

| 场景 | 备份范围 | 频率 | 保留期 |
|---|---|---|---|
| 生产环境 | 全量 | 每日 | 30天 |
| 配置变更前 | 指定命名空间 | 手动 | 7天 |
| 集群迁移 | 全量 | 一次性 | 迁移完成后删除 |

---

## Velero 安装

```bash
brew install velero

# 安装到集群（以 AWS S3 为例）
velero install \
  --provider aws \
  --bucket velero-backups \
  --secret-file ./credentials-velero \
  --backup-location-config region=ap-northeast-1 \
  --snapshot-location-config region=ap-northeast-1
```

---

## 备份操作

```bash
# 全量备份
velero backup create full-backup

# 备份指定命名空间
velero backup create prod-backup --include-namespaces production

# 排除资源
velero backup create app-backup \
  --include-namespaces production \
  --exclude-resources secrets

# 查看备份
velero backup get
velero backup describe full-backup
```

---

## 恢复操作

```bash
# 恢复全部
velero restore create --from-backup full-backup

# 恢复到新命名空间
velero restore create --from-backup prod-backup \
  --namespace-mappings production:production-restored

# 仅恢复指定资源
velero restore create --from-backup full-backup \
  --include-resources deployments,services
```

---

## 定时备份

```yaml
apiVersion: velero.io/v1
kind: Schedule
metadata:
  name: daily-backup
  namespace: velero
spec:
  schedule: "0 2 * * *"    # 每天凌晨2点
  template:
    includedNamespaces:
    - production
    - staging
    ttl: 720h              # 保留30天
```

---

## 常用命令

```bash
# 查看备份状态
velero backup get
velero backup logs <backup-name>

# 查看恢复状态
velero restore get
velero restore describe <restore-name>

# 删除备份
velero backup delete <backup-name>
```

## 与红线 / Critical 交叉

- 备份是 L4 数据恢复（详见 `../sre/rollback-strategies.md`）的前置条件
- 删除 PVC 触发 Critical #4 — 必须先验证备份存在
- 跨集群恢复（`namespace-mappings`）是流量切向 Critical #1 的常见手段
