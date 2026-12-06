# GitLab CI 工作流


**前提**：已完成 SRE 共性前置步骤（参 `../sre/prerequisites.md`）。

## 流水线设计原则（跨平台共享）

1. **快速反馈**：尽早失败，缩短反馈周期
2. **并行执行**：独立任务并行运行
3. **缓存优化**：复用依赖和构建产物
4. **环境隔离**：不同环境独立部署
5. **安全优先**：密钥管理、权限最小化

## § CI/CD 分支（GitLab 路径）

### 第一步：确认平台

本知识库聚焦 **GitLab CI** 流水线编排与验证。

### 第二步：设计流水线 stages

```mermaid
flowchart LR
    Lint --> Test --> Security --> Build --> DeployStaging["Deploy<br/>Staging"] --> DeployProduction["Deploy<br/>Production<br/>(manual)"]
```

### 第三步：编写 `.gitlab-ci.yml`

读取 `operations.md` 获取模板。关键优化点：

- **依赖缓存**：Go modules / npm / Docker layers（YAML anchor 复用）
- **并行构建**：`parallel.matrix`
- **环境隔离**：dev → staging → production 逐级推进
- **安全扫描**：trivy 镜像 / 文件系统 CVE 扫描
- **secret 注入**：通过 GitLab CI Variables（Protected + Masked），**禁止明文进 yml**（红线 #1 + 流程红线 #11）
- **生产部署 `when: manual`**（红线 #2）+ Protected environment 限制人员
- **生产部署前 dry-run**（红线 #4 + 流程红线 #10）

### 第四步：验证 + dry-run

- GitLab CI Lint（项目 > CI/CD > Editor > Validate）
- MR 视图查看 pipeline 模拟运行
- staging 环境跑通后再 manual 触发 production

### 第五步：反方视角自检 + 交付

跨分支统一反方视角四问见 `../sre/anti-views.md`。CI/CD 场景重点：

- 回滚四问：deploy job 含 fallback rollback step？
- 影响半径四问：matrix 触发的服务范围？

---

## § Lite 模式（GitLab CI）

详细规则见 `../sre/red-lines.md`（红线 #6）与 `../sre/prerequisites.md`。

GitLab CI 场景的 Lite 边界：
- 仅改单 script 命令
- 仅改 cache key 公式
- 仅升级 image 版本（同 major）

**越界**（中断升级）：
- 改 `stages:` 顺序
- 加 / 删 stage / job
- 改 environment / `when: manual` 保护
- 改 variables 注入逻辑

## 工作流红线交叉

| 步骤 | 触发的红线检查 |
|---|---|
| 第三步编写 | red-lines.md #1-#5 + ../sre/red-lines.md #11 |
| 第四步验证 | ../sre/red-lines.md #10 |
| 第五步自检 | ../sre/anti-views.md 四问 + ../sre/red-lines.md #7 #9 |

## Critical 上报触发（CI/CD 场景）

参 `../sre/critical-escalation.md`。GitLab CI 场景特殊：

- 改 deploy job 的 cluster context（DNS 切换 / 切集群）→ Critical #1
- pipeline 中跑 DDL（migration job）→ Critical #2（必须 backward compat 评估）
- pipeline 改 cloud IAM policy → Critical #3
- pipeline 含 `kubectl delete deployment/...` → Critical #4
- pipeline 在 log 中暴露 secret → Critical #5
