# GitLab CI Debug 指南

`.gitlab-ci.yml` 流水线失败排查、日志分析、本地复现。`## 常见问题`。

## 失败分类

| 症状 | 可能原因 | 排查 |
|---|---|---|
| Job 直接红 | 命令退出码非 0 | 看具体 job 日志 |
| 卡住超时 | 网络 / 死锁 / 输出缓冲 | `timeout: 30 minutes` + 日志末尾看最后输出 |
| Cache miss | key 公式错 | 检查 `cache.key: ${CI_COMMIT_REF_SLUG}` |
| 镜像 push 失败 | $CI_REGISTRY_USER token 过期 | 用 `$CI_JOB_TOKEN` 替代 |
| Deploy 失败 | kubeconfig 错 / image pull error | 同时查 K8s 端 `kubectl describe` |
| `services:` 启动失败 | 网络配置 / 端口冲突 | 看 services container 的 logs |

## 调试技巧

### 1. 本地跑 .gitlab-ci.yml

```bash
# gitlab-runner exec（注意：仅支持单 job）
gitlab-runner exec docker test
gitlab-runner exec docker --env REDIS_HOST=redis test

# 用 docker-compose 模拟 services
docker-compose -f .gitlab-ci-services.yml up -d
```

### 2. CI Lint（语法验证）

GitLab UI: 项目 > CI/CD > Editor > Validate

或 API：

```bash
curl --header "Content-Type: application/json" \
  https://gitlab.example.com/api/v4/projects/$PROJECT_ID/ci/lint \
  --data "@.gitlab-ci.yml"
```

### 3. 启用 trace 日志

```yaml
variables:
  CI_DEBUG_TRACE: "true"     # ⚠️ 会暴露 secret 值（即使 masked）— 仅短期 debug 用
```

⚠️ debug 完成立即关闭，否则会暴露 secret（红线 #1）。

### 4. retry / interruptible

```yaml
test:
  script:
    - go test ./...
  retry:
    max: 2
    when:
      - runner_system_failure
      - stuck_or_timeout_failure
  interruptible: true        # 新 pipeline 推送时取消旧 pipeline
```

---

## 常见问题（来自源）

### Q: 如何处理密钥？

1. 使用 GitLab CI Variables（Protect + Mask）
2. 不要在日志中打印敏感信息
3. 使用 mask 功能隐藏输出

```yaml
job:
  script:
    - curl -H "Authorization: $API_TOKEN" ...
  # 不要 echo $API_TOKEN
```

### Q: 如何加速构建？

1. 使用缓存（依赖、Docker 层）— 参 `operations.md` 缓存优化
2. 并行执行独立任务（`parallel.matrix`）
3. 使用 self-hosted GitLab Runner（更快网络 + 缓存）
4. 优化 Dockerfile（多阶段构建）— 参 `../docker/operations.md`

### Q: 如何处理数据库迁移？

```yaml
db_migration:
  stage: deploy-staging
  script:
    - kubectl run migration --image=$DOCKER_IMAGE --restart=Never \
        --command -- /app/migrate up
    - kubectl wait --for=condition=Ready pod/migration --timeout=60s
    - kubectl logs migration
    - kubectl delete pod migration
  when: manual                    # DDL 触发 Critical #2
```
