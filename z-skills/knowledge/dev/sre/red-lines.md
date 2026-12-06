# SRE 跨技术栈流程红线

跨 docker / kubernetes / github-actions / gitlab-ci / observability 共享的 SRE 流程红线（不是技术栈编码红线）。

各技术栈编码红线见各自 `red-lines.md`：
- docker: `../docker/red-lines.md`
- kubernetes: `../kubernetes/red-lines.md`
- gitlab-ci: `../gitlab-ci/red-lines.md`

## 跨技术栈流程红线

| # | 规则 | 强度 | 违反后果 | 适用场景 |
|---|---|---|---|---|
| 5 | tasks.md 不写「关键设计决策」/「设计决策」/「实施决策」章节 → 决策属 spec / PR description，不属于实施任务清单 | 🔴（v3 流程）| lint L9（error 级）阻止 commit | 所有 dev-* tasks.md |
| 6 | 不允许 AI 自主判定为「小改动」绕流程 → Lite 模式只接受用户**明文声明**（`--lite` 或「这是小改动，走 Lite 模式」） | 🔴（v3 流程）| AI 自判属违规 | 所有 SRE 任务进入 Lite 前 |
| 7 | 每个 forward path 必须有可执行的 rollback 命令（rollback drill） → tasks.md 必须包含 rollback 段，写明具体命令；规划提案中 `rollback_plan.drill_passed` 必须为 true 才能进入实施 | 🔴 硬约束 | 故障时 rollback 命令实际不可用 = 灾难 | 任何变更前 |
| 8 | 新增 service / metric 必须有 SLO + alert + receiver + runbook URL → 缺任一项视为监控盲点 | 🔴 硬约束 | 监控盲点 = 故障无法发现 / 处理 | 监控变更，详见 `./monitoring-check.md` |
| 9 | PR / 变更必须填影响面声明（流量类型 / 数据风险 / 受众）→ 三字段必填 | 🔴 硬约束 | 用户无法判断变更风险 | 所有变更 PR / tasks.md |
| 10 | 不可逆操作前必须 dry-run → `kubectl apply --dry-run=client -o yaml` / `terraform plan` / `helm template` / `helm diff` / `argocd app diff` 至少一种 | 🔴 硬约束 | 直接 apply 引发不可恢复事故 | 变更操作前 |
| 11 | Secret 不允许明文进 git（即使是 base64 encoded）→ 必须走 sealed-secrets / external-secrets / Vault / cloud KMS；ConfigMap 不允许装敏感值 | 🔴 硬约束 | git 历史泄漏 secret = 安全事故 | 任何 K8s YAML / CI yml / Dockerfile / repo |

## 强度说明

- 🔴 硬约束：违反阻断 commit / PR；reviewer 必报 Critical
- 🟡 决策建议：违反需在 spec.md 写明 reasoning
- 🟢 模式参考：可视情况采用

## 与各技术栈红线协作

| 流程红线 | 技术栈红线交叉 |
|---|---|
| #7 rollback drill | `../kubernetes/` 提供 `kubectl rollout undo` 命令模板；`../docker/` 镜像版本化（红线 #1）使 rollback 可定位 |
| #8 监控盲点 | `./monitoring-check.md` 完整展开 |
| #9 影响面声明 | 在 `./blast-radius.md` 详述 4 字段 |
| #10 dry-run | `../kubernetes/operations.md` `kubectl apply --dry-run=client`；`../docker/` `docker build`；CI 流水线 plan 阶段 |
| #11 secret 不入 git | `../kubernetes/` SealedSecret/ExternalSecrets；`../docker/red-lines.md` #3（不入 ARG/ENV）；GitHub Actions `secrets:` 段；`../gitlab-ci/` `variables:` masked |

## 反例

```yaml
# ❌ 红线 #5：tasks.md 写决策
## 关键设计决策
- 选 PostgreSQL 因为我们已有运维经验
# 应放 spec.md

# ❌ 红线 #6：AI 自判
"这只是改一个 image tag，应该是小改动，跳过资产扫描"
# AI 不允许自判，必须用户明文 --lite

# ❌ 红线 #7：rollback 写但未 drill
rollback_plan:
  command: kubectl rollout undo deployment/app
  drill_passed: false       # ← 不允许进入实施

# ❌ 红线 #11：secret 进 git
apiVersion: v1
kind: Secret
data:
  password: cGFzc3dvcmQxMjM=    # base64 不算保护
```

## 流程红线在 review 中的命中

reviewer 子代理派遣时**必须**注入本文件，跑以下校验：

```bash
# #5 spec.md §7 Tasks 段 决策章节
grep -n "## 关键设计决策\|## 设计决策\|## 实施决策" docs/dev-spec/spec/*/spec.md && echo "FAIL: 红线 #5（决策应在 §3，不在 §7）"

# #7 rollback drill_passed
grep -n "drill_passed: *true" docs/dev-spec/spec/*/deploy-plan.md || echo "FAIL: 红线 #7"

# #9 影响面声明三字段
for f in scope upstream_impact data_risk audience; do
  grep -q "$f" docs/dev-spec/spec/*/deploy-plan.md || echo "FAIL: 红线 #9 缺 $f"
done

# #11 secret 进 git
grep -rnE "(password|api_key|token).*: *['\"][a-zA-Z0-9]{8,}" --include='*.yaml' --include='*.yml' .
```
