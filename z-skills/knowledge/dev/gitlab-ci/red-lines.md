# GitLab CI 红线

GitLab CI 平台硬约束。跨技术栈流程红线见 `../sre/red-lines.md`。

| # | 规则 | 强度 | 违反后果 | 适用场景 |
|---|---|---|---|---|
| 1 | CI Variables 不允许 echo / log；mask 必须开启 | 🔴 硬约束 | secret 泄漏（流程红线 #11 联动） | 任何用到 `$CI_*` / project variables 的 step |
| 2 | production 部署 job 必须 `when: manual` 或配 protected branch + protected environment | 🔴 硬约束 | 任何 commit 即生产部署 = 失控 | `environment: production` 的 job |
| 3 | 镜像 tag 必须用 `$CI_COMMIT_SHA` 或 `$CI_COMMIT_TAG` — 禁 `latest`（与 docker 红线 #1 联动） | 🔴 硬约束 | 部署源不可重现 | docker build / image tag 字段 |
| 4 | 部署到生产前必须含 dry-run script step（红线 #10 落实点） | 🔴 硬约束 | 直接 apply 生产 | deploy_production job |
| 5 | image 字段必须 pin 版本（不允许 `image: foo:latest`） | 🟡 决策建议 | 不可重现的 CI | `image:` 字段 |

## 强度说明

- 🔴 硬约束：违反阻断 MR；reviewer 必报 Critical
- 🟡 决策建议：违反需在 spec.md 写明 reasoning

## 红线交叉

| 红线 | 与其他知识库交叉 |
|---|---|
| #1 secrets | 与 `../sre/red-lines.md` #11（secret 不入 git）联动 |
| #3 image tag | 与 `../docker/red-lines.md` #1（latest 禁）联动 |
| #4 dry-run | 与 `../sre/red-lines.md` #10 + `../kubernetes/operations.md` `kubectl --dry-run=client` 联动 |

## 反例

```yaml
# ❌ 红线 #1 违反
deploy:
  script:
    - echo "API_KEY=$API_KEY"            # secret 进 log

# ❌ 红线 #2 违反（无 manual 保护）
deploy_production:
  stage: deploy
  script:
    - kubectl apply -f k8s/
  rules:
    - if: $CI_COMMIT_BRANCH == "main"

# ❌ 红线 #3 违反
build:
  script:
    - docker build -t myregistry/app:latest .

# ❌ 红线 #5 违反
test:
  image: golang:latest         # 浮动版本

# ✅ 正确
test:
  image: golang:1.22
deploy_production:
  stage: deploy
  when: manual                  # 红线 #2
  script:
    - kubectl apply -f k8s/ --dry-run=client    # 红线 #4
    - kubectl apply -f k8s/
build:
  script:
    - docker build -t $CI_REGISTRY_IMAGE:$CI_COMMIT_SHA .   # 红线 #3
```
