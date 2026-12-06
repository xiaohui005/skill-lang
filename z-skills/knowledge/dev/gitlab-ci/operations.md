# GitLab CI 操作模板

GitLab CI `.gitlab-ci.yml` 完整配置 + cache / rules / services / environments 范式。
GitLab CI 段。

## 完整流水线

```yaml
# .gitlab-ci.yml
stages:
  - lint
  - test
  - security
  - build
  - deploy-staging
  - deploy-production

variables:
  DOCKER_IMAGE: $CI_REGISTRY_IMAGE:$CI_COMMIT_SHA       # 红线 #3
  GO_VERSION: "1.22"

# 缓存配置（YAML anchor）
.go-cache: &go-cache
  cache:
    key: ${CI_COMMIT_REF_SLUG}-go
    paths:
      - .go/pkg/mod/

# 1. 代码检查
lint:
  stage: lint
  image: golangci/golangci-lint:latest
  <<: *go-cache
  script:
    - golangci-lint run --timeout 5m
  rules:
    - if: $CI_PIPELINE_SOURCE == "merge_request_event"
    - if: $CI_COMMIT_BRANCH == "main"
    - if: $CI_COMMIT_BRANCH == "develop"

# 2. 测试阶段（含 services）
test:
  stage: test
  image: golang:$GO_VERSION
  <<: *go-cache
  services:
    - mysql:8.0
    - redis:7-alpine
  variables:
    MYSQL_ROOT_PASSWORD: root
    MYSQL_DATABASE: test
    DB_HOST: mysql
    REDIS_HOST: redis
  script:
    - go test -v -race -coverprofile=coverage.out ./...
  coverage: '/coverage: \d+.\d+%/'
  artifacts:
    reports:
      coverage_report:
        coverage_format: cobertura
        path: coverage.xml

# 3. 安全扫描
security:
  stage: security
  image:
    name: aquasec/trivy:latest
    entrypoint: [""]
  script:
    - trivy fs --exit-code 1 --severity CRITICAL,HIGH .
  allow_failure: false

# 4. 构建阶段
build:
  stage: build
  image: docker:latest
  services:
    - docker:dind
  before_script:
    - docker login -u $CI_REGISTRY_USER -p $CI_REGISTRY_PASSWORD $CI_REGISTRY
  script:
    - docker build -t $DOCKER_IMAGE .
    - docker push $DOCKER_IMAGE
  rules:
    - if: $CI_COMMIT_BRANCH == "main"
    - if: $CI_COMMIT_BRANCH == "develop"

# 5. Staging 部署
deploy_staging:
  stage: deploy-staging
  image: bitnami/kubectl:latest
  environment:
    name: staging
    url: https://staging.example.com
  script:
    - kubectl config use-context staging
    - kubectl set image deployment/app app=$DOCKER_IMAGE -n staging --dry-run=client -o yaml
    - kubectl set image deployment/app app=$DOCKER_IMAGE -n staging
    - kubectl rollout status deployment/app -n staging --timeout=300s
  rules:
    - if: $CI_COMMIT_BRANCH == "develop"

# 6. 生产部署（手动触发 — 红线 #2）
deploy_production:
  stage: deploy-production
  image: bitnami/kubectl:latest
  environment:
    name: production
    url: https://example.com
  script:
    - kubectl config use-context production
    - kubectl set image deployment/app app=$DOCKER_IMAGE -n production --dry-run=client -o yaml    # 红线 #4
    - kubectl set image deployment/app app=$DOCKER_IMAGE -n production
    - kubectl rollout status deployment/app -n production --timeout=300s
  when: manual                                            # 红线 #2
  rules:
    - if: $CI_COMMIT_BRANCH == "main"
```

## 最佳实践

### 缓存优化

```yaml
# 全局缓存
.cache-template: &cache-template
  cache:
    key: ${CI_COMMIT_REF_SLUG}
    paths:
      - .cache/pip
      - node_modules/
      - vendor/
    policy: pull-push      # pull-push（默认） / pull / push

# Docker layer cache（buildkit）
build:
  variables:
    DOCKER_BUILDKIT: 1
    BUILDX_CACHE: /tmp/.buildx-cache
  cache:
    key: docker-layers-${CI_COMMIT_REF_SLUG}
    paths:
      - /tmp/.buildx-cache
```

### 并行 / matrix（GitLab 13.10+）

```yaml
build:
  parallel:
    matrix:
      - SERVICE: [api, user-rpc, order-rpc]
        DOCKERFILE: Dockerfile.${SERVICE}
  script:
    - docker build -f $DOCKERFILE -t $CI_REGISTRY_IMAGE/$SERVICE:$CI_COMMIT_SHA .
```

### Rules（条件触发）

```yaml
deploy_production:
  rules:
    - if: $CI_COMMIT_BRANCH == "main" && $CI_PIPELINE_SOURCE == "push"
      when: manual                          # 红线 #2
    - if: $CI_COMMIT_TAG =~ /^v\d+/
      when: on_success
    - when: never                           # 默认不触发
```

### Environment 保护

```yaml
deploy_production:
  environment:
    name: production
    url: https://example.com
    deployment_tier: production              # 标记部署等级
    on_stop: stop_production                 # 关联 stop job
    auto_stop_in: 7 days                     # 临时环境自动清理
```

GitLab Settings > CI/CD > Protected environments：仅指定用户能 manual deploy。

### 失败通知

```yaml
deploy_production:
  script:
    - kubectl apply -f k8s/
  after_script:
    - |
      if [ "$CI_JOB_STATUS" = "failed" ]; then
        curl -X POST $SLACK_WEBHOOK -d '{"text":"Deploy failed for $CI_COMMIT_SHA"}'
      fi
```

### 内置回滚

```yaml
deploy_production:
  script:
    - kubectl set image deployment/app app=$DOCKER_IMAGE -n production
    - |
      if ! kubectl rollout status deployment/app -n production --timeout=300s; then
        echo "Deployment failed, rolling back..."
        kubectl rollout undo deployment/app -n production
        exit 1
      fi
```

### 数据库迁移（K8s Job）

```yaml
db_migration:
  stage: deploy-staging
  script:
    - |
      kubectl run migration --image=$DOCKER_IMAGE --restart=Never \
        --command -- /app/migrate up
      kubectl wait --for=condition=Ready pod/migration --timeout=60s
      kubectl logs migration
      kubectl delete pod migration
  when: manual                               # DDL 触发 Critical #2
  rules:
    - if: $CI_COMMIT_BRANCH == "main"
```

DDL 触发 Critical #2，参 `../sre/critical-escalation.md`。

---

## CI Variables 管理

| 位置 | 用途 |
|---|---|
| Project Variables | 项目级 |
| Group Variables | 组级（多项目共享） |
| Instance Variables | 平台级（自托管 GitLab） |
| Protected branches/tags | 限制 variables 可见范围 |

**红线 #1**：production 类 variables 必须勾选 `Protect variable` + `Mask variable`。

## 内置 GitLab 变量速查

| 变量 | 含义 |
|---|---|
| `$CI_COMMIT_SHA` | 完整 commit SHA |
| `$CI_COMMIT_SHORT_SHA` | 短 SHA |
| `$CI_COMMIT_REF_NAME` | 分支 / tag 名 |
| `$CI_COMMIT_REF_SLUG` | url 安全的分支名 |
| `$CI_COMMIT_TAG` | tag 名（push tag 时） |
| `$CI_PIPELINE_SOURCE` | push / merge_request_event / schedule / web 等 |
| `$CI_REGISTRY` | GitLab Container Registry 地址 |
| `$CI_REGISTRY_IMAGE` | 当前 project 的 registry 路径 |
| `$CI_JOB_TOKEN` | job 临时 token |
