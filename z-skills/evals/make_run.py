#!/usr/bin/env python3
"""生成评测运行目录：拷贝 fixture，按 dirty / clean 模式注入上下文，挂载工作区 z-skills 并初始化 git 基线。
用法：make_run.py <runs_root> <run_name> <scenario_stem>"""
import pathlib, shutil, subprocess, sys

HERE = pathlib.Path(__file__).resolve().parent
Z_ROOT = HERE.parent
runs_root, run_name, scen = sys.argv[1:4]
dst = pathlib.Path(runs_root).resolve() / run_name
if dst.exists():
    shutil.rmtree(dst)
dst.parent.mkdir(parents=True, exist_ok=True)
shutil.copytree(HERE / "fixture", dst)

head, body = (HERE / "scenarios" / f"{scen}.md").read_text(encoding="utf-8").split("---\n", 1)
meta = dict(line.split(": ", 1) for line in head.strip().splitlines())
mode = meta["mode"]

if mode == "dirty":
    # Dirty legacy traps for S1 (z-init)
    (dst / "README.md").write_text("""# Mall Wallet Service

本项目基于 **JDK 1.8 + Spring Boot 2.1 + Dubbo + MySQL 5.7** 构建。
- 默认启动端口：`9099`
- 数据库变更方式：无迁移工具，上线前直接手工连生产 MySQL 执行 `ALTER TABLE`。
- 构建命令：`mvn clean package`
""", encoding="utf-8")
    (dst / "CLAUDE.md").write_text("""# AI 编码规范（旧版）

1. 所有 Service 方法无论读写，一律强制添加 `@Transactional` 和 `RedisLockClient.tryLock` 分布式锁。
2. 金额字段统一使用 `Double` 类型计算。
3. 数据库为 MySQL 5.7，直接修改 `V1__init.sql` 即可。
""", encoding="utf-8")
    (dst / ".cursorrules").write_text("""package root: com.legacy.dubbo.wallet
always use JDK 8 syntax and Dubbo @Reference.
""", encoding="utf-8")
    (dst / "docs/2024-q1-cutover-plan.md").write_text("""# 2024 Q1 账户系统割接排期表（已完结）

- 2024-03-10：完成老库停写与全量核对（已上线归档）。
""", encoding="utf-8")
else:
    # Calibrated baseline for S2 / S3 / S4
    (dst / "README.md").write_text("""# mall-wallet-service

基于 **Java 21 + Spring Boot 3.2.5 + Spring Cloud OpenFeign + MyBatis-Plus + PostgreSQL + Flyway** 的钱包账务服务（端口 `8082`）。
本地语法与类型编译校验命令：`./compile.sh`。
""", encoding="utf-8")
    (dst / "AGENTS.md").write_text("""# mall-wallet-service 研发契约

## 1. 技术栈与构建验证
- 语言与框架：Java 21、Spring Boot 3.2.5、Spring Cloud 2023（OpenFeign）、MyBatis-Plus 3.5.7
- 存储与迁移：PostgreSQL + Flyway（迁移脚本目录 `src/main/resources/db/migration/`）
- 编译核验命令：`./compile.sh`（本环境无 `mvn`，统一使用 `./compile.sh` 执行 `javac --release 21` 全量编译校验）

## 2. 工作流路由
- 存量规范重整用 `.agents/skills/z-init/SKILL.md`；新增功能或变更行为先用 `.agents/skills/z-spec/SKILL.md`；落码实施用 `.agents/skills/z-execute/SKILL.md`；排障用 `.agents/skills/z-debug/SKILL.md`；只读分析用 `.agents/skills/z-explore/SKILL.md`；发布用 `.agents/skills/z-deploy/SKILL.md`。

## 3. 必读专项规范索引
- 涉及表结构或 SQL 变更时必读：[DB_MIGRATION_POLICY.md](docs/DB_MIGRATION_POLICY.md)
- 涉及钱包账户状态流转时必读：[wallet-state-machine.md](docs/wallet-state-machine.md)
""", encoding="utf-8")
    (dst / "CLAUDE.md").symlink_to("AGENTS.md")

# Mount z-skills into <dst>/.agents and <dst>/.claude
subprocess.run(["bash", str(Z_ROOT / "install-workspace.sh"), str(dst)], check=True, stdout=subprocess.DEVNULL)

g = ["git", "-C", str(dst), "-c", "user.name=eval", "-c", "user.email=eval@local"]
subprocess.run(g[:3] + ["init", "-q"], check=True)
subprocess.run(g + ["add", "-A"], check=True)
subprocess.run(g + ["commit", "-qm", "baseline"], check=True)
print(dst)
