# GitLab CI Review 检查清单

CI/CD 流水线变更的 review 关卡。

## 1. 红线合规检查

| # | 检查项 | grep / 命令 |
|---|---|---|
| R1 | 无 `echo $XXX_TOKEN` / `echo $API_KEY` 字面量 | `grep -nE 'echo.*\$[A-Z_]+' .gitlab-ci.yml` |
| R2 | 生产部署 job 含 `when: manual` 或 protected branch + protected environment | `grep -B2 -A8 'environment:.*production' .gitlab-ci.yml \| grep when` |
| R3 | image / docker tag 用 `$CI_COMMIT_SHA` 或 `$CI_COMMIT_TAG` — 无 `:latest` | `grep -E ':latest' .gitlab-ci.yml` |
| R4 | deploy_production job 含 `--dry-run` step | `grep -B2 -A10 'deploy_production' .gitlab-ci.yml \| grep dry-run` |
| R5 | 所有 `image:` 字段 pin 版本 | `grep -E '^[ -]+image:.*:latest' .gitlab-ci.yml` |

## 2. 流水线结构检查

- [ ] `stages:` 顺序合理（lint → test → security → build → deploy）
- [ ] dependencies 用 `needs:` 显式声明（避免顺序串行等待）
- [ ] MR 触发与 push 触发区分清楚（MR 不应直接部署生产）
- [ ] `rules:` / `only:` 避免无关变更触发

## 3. Variables / 权限

- [ ] CI Variables 中所有敏感项勾选 `Protect variable` + `Mask variable`
- [ ] Protected environment 配置 deploy access 限制
- [ ] `dependencies:` 段排除不需要的 artifacts（避免传递）

## 4. 缓存有效性

- [ ] cache key 含 lockfile hash 或 `$CI_COMMIT_REF_SLUG`
- [ ] `policy: pull-push` / `pull` 区分清楚（构建 push，测试 pull）
- [ ] cache size 合理

## 5. 反方视角四问（CI/CD 场景重点）

参 `../sre/anti-views.md`。CI/CD 场景必答：

| 反方视角 | CI/CD 场景重点 |
|---|---|
| 回滚四问 | deploy job 含 fallback rollback step？rollback 镜像 tag 怎么定位？ |
| 告警覆盖四问 | pipeline 失败有 Slack/PD 通知？|
| 影响半径四问 | matrix 触发的服务范围？deploy 影响哪些 namespace？|
| 可回滚性四问 | 灰度阶段在 pipeline 中是否有 stop point + rollback gate？|

## 6. Critical 上报触发（CI/CD 场景）

参 `../sre/critical-escalation.md`。GitLab CI 场景特殊：

- 改 deploy job 的 cluster context → Critical #1 流量切向
- pipeline 中跑 DDL（migration job）→ Critical #2
- pipeline 改 cloud IAM policy → Critical #3
- pipeline 含 `kubectl delete deployment/...` → Critical #4
- pipeline 在 log 中暴露 secret → Critical #5

## 7. 危险信号

- "secret 直接 echo 一下调试" → 红线 #1
- "image latest 让最新代码自动生效" → 红线 #3
- "production 不加 manual，自动部署快" → 红线 #2，自动部署失控
