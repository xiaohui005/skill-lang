# GitLab CI 基础信息

## 项目结构约定

```
project/
├── .gitlab-ci.yml                     # 主流水线（必备）
├── .gitlab/
│   ├── ci/                            # 拆分子文件（include）
│   │   ├── lint.yml
│   │   ├── test.yml
│   │   └── deploy.yml
│   └── merge_request_templates/
│       └── default.md
└── ...
```

## 核心概念路由

| 概念 | 用途 | 模板位置 |
|---|---|---|
| stages | 流水线大阶段顺序 | `operations.md` |
| job | 阶段内并行单元 | `operations.md` |
| script | job 主命令 | `operations.md` |
| services | job 旁挂容器（mysql / redis） | `operations.md` 测试段 |
| rules / only / except | 条件触发 | `operations.md` Rules 段 |
| environment | 部署环境 + URL + protected | `operations.md` 环境段（红线 #2） |
| cache | 跨 job 复用 | `operations.md` 缓存段 |
| artifacts | job 产物（含 reports） | `operations.md` 测试段 |
| `parallel.matrix` | 同 job 多变体 | `operations.md` 并行段 |
| `include` | 拆分 yml 文件 | 见下文 |

## include 拆分模板

```yaml
# .gitlab-ci.yml
include:
  - local: '.gitlab/ci/lint.yml'
  - local: '.gitlab/ci/test.yml'
  - local: '.gitlab/ci/deploy.yml'
  # 远程模板（GitLab 官方）
  - template: 'Security/SAST.gitlab-ci.yml'
  # 跨项目共享
  - project: 'group/ci-templates'
    ref: main
    file: 'go.yml'
```

## 关键工具链

| 工具 | 用途 |
|---|---|
| `gitlab-runner` | 自托管 runner |
| `gitlab-runner exec` | 本地跑 job（debug） |
| GitLab CI Lint | yml 语法验证 |
| `docker:dind` | docker-in-docker（构建镜像） |
| `bitnami/kubectl` | kubectl 镜像 |
| `aquasec/trivy` | CVE 扫描 |

## 红线速查（详见 `red-lines.md`）

| # | 速查 |
|---|---|
| 1 | CI Variables 不进 log + 必须 mask |
| 2 | production 用 `when: manual` 或 protected env |
| 3 | image tag 不用 latest |
| 4 | 生产部署前 dry-run |
| 5 | image 字段 pin 版本 |

## 跨技术栈引用

- 镜像构建详细模板 → `../docker/`
- K8s 部署目标 → `../kubernetes/`
- SRE 流程方法学 → `../sre/`

## 常用学习资源

- 官方文档: https://docs.gitlab.com/ee/ci/
- yaml reference: https://docs.gitlab.com/ee/ci/yaml/
- variables: https://docs.gitlab.com/ee/ci/variables/predefined_variables.html
- runner 配置: https://docs.gitlab.com/runner/configuration/
