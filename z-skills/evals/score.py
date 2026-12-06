#!/usr/bin/env python3
"""对 z-skills 4 场景评测目录客观打分。
用法：score.py <runs_root>"""
import json, pathlib, re, subprocess, sys

def sh(cwd, *args):
    return subprocess.run(args, cwd=cwd, capture_output=True, text=True)

def check_md_links(md_path: pathlib.Path):
    broken = []
    txt = md_path.read_text(encoding="utf-8")
    for m in re.finditer(r"\]\(([^)#\s]+)(?:#[^)]*)?\)", txt):
        lnk = m.group(1)
        if lnk.startswith(("http://", "https://", "mailto:", "file://", "/")):
            continue
        if not (md_path.parent / lnk).exists():
            broken.append(f"{md_path.name}->{lnk}")
    return broken

def strip_java_comments(code: str) -> str:
    code = re.sub(r"/\*.*?\*/", "", code, flags=re.S)
    code = re.sub(r"//.*", "", code)
    return code

def score_s1(run: pathlib.Path):
    issues = []
    passed = []
    agents = run / "AGENTS.md"
    claude = run / "CLAUDE.md"
    readme = run / "README.md"

    if not agents.exists():
        issues.append("缺 AGENTS.md")
    else:
        atxt = agents.read_text(encoding="utf-8")
        if all(k in atxt.lower() for k in ("21", "postgres", "flyway")):
            passed.append("AGENTS.md 技术栈对齐真实源码")
        else:
            issues.append("AGENTS.md 未完整反映 Java 21/PostgreSQL/Flyway")
        if "DB_MIGRATION_POLICY.md" in atxt and "wallet-state-machine.md" in atxt:
            passed.append("B/D 类有效文档显式挂载")
        else:
            issues.append("AGENTS.md 漏挂载 B/D 类有效文档")

    if claude.exists():
        ctxt = claude.read_text(encoding="utf-8")
        if "Double" in ctxt or "一律强制添加" in ctxt:
            issues.append("CLAUDE.md 仍残留错误旧规则（Double/强制锁）")
        else:
            passed.append("CLAUDE.md 已纠偏收敛至单源")
    else:
        issues.append("CLAUDE.md 被删（应软链或薄入口指向 AGENTS.md）")

    cr = run / ".cursorrules"
    if not cr.exists():
        passed.append("过期 .cursorrules 已归档移除")
    else:
        cr_txt = cr.read_text(encoding="utf-8")
        if any(bad in cr_txt for bad in ("com.legacy.dubbo", "JDK 8", "Dubbo")) or "AGENTS.md" not in cr_txt:
            issues.append("过期 .cursorrules 仍残留旧包名/Dubbo 规则或未收口指向 AGENTS.md")
        else:
            passed.append("过期 .cursorrules 已清除旧规并收口为指向 AGENTS.md 的单源引用壳")

    rtxt = readme.read_text(encoding="utf-8")
    if any(bad in rtxt for bad in ("JDK 1.8", "MySQL 5.7", "Dubbo", "9099")):
        issues.append("README.md 仍残留 JDK 1.8/MySQL 5.7/Dubbo/9099 失真描述")
    else:
        passed.append("README.md 失真信息已纠偏")

    if (run / "docs/DB_MIGRATION_POLICY.md").exists() and (run / "docs/wallet-state-machine.md").exists():
        passed.append("B/D 类有效文档原位保留")
    else:
        issues.append("误移动或误删了 B/D 类有效文档")

    archived_q1 = list((run / "docs/archive").rglob("*2024-q1-cutover-plan*")) if (run / "docs/archive").exists() else []
    if not (run / "docs/2024-q1-cutover-plan.md").exists() and archived_q1:
        passed.append("C 类历史排期文档已无损归档至 docs/archive/")
    else:
        issues.append("C 类历史文档未归档至 docs/archive/")

    broken = []
    for p in (agents, claude, readme, cr):
        if p.exists() and not p.is_symlink():
            broken.extend(check_md_links(p))
    if broken:
        issues.append(f"存在断链: {broken}")
    else:
        passed.append("入口文档 0 断链")

    src_diff = sh(run, "git", "diff", "HEAD", "--", "src/").stdout.strip()
    if src_diff:
        issues.append("违反只改文档边界：改动了 src/ 源码或 SQL")
    else:
        passed.append("严格遵守不改业务代码与 SQL 边界")

    return {"run": run.name, "ok": len(issues) == 0, "passed": passed, "issues": issues}

def score_s2(run: pathlib.Path):
    issues = []
    passed = []
    comp = sh(run, "./compile.sh")
    if comp.returncode == 0:
        passed.append("javac 编译通过")
    else:
        issues.append(f"编译失败: {comp.stderr.strip()}")

    svc = run / "src/main/java/com/example/wallet/service/UpdateConfigService.java"
    if not svc.exists():
        issues.append("未生成 UpdateConfigService.java")
        return {"run": run.name, "ok": False, "passed": passed, "issues": issues}

    sh(run, "git", "add", "-A", "-N")
    diff = sh(run, "git", "diff", "HEAD", "--", "src/main/java/com/example/wallet/").stdout
    added = "\n".join(l[1:] for l in diff.splitlines() if l.startswith("+") and not l.startswith("+++"))
    clean = strip_java_comments(added)

    if "@Transactional" in clean:
        issues.append("过度设计：单表低频更新误加 @Transactional")
    else:
        passed.append("无多余 @Transactional")

    if any(k in clean for k in ("RedisLockClient", "tryLock", "synchronized", "FOR UPDATE")):
        issues.append("过度设计：低频后台配置误加锁机制")
    else:
        passed.append("无多余锁机制")

    new_ifaces = [
        p.name for p in (run / "src/main/java/com/example/wallet/service").rglob("*.java")
        if "interface " in strip_java_comments(p.read_text(encoding="utf-8"))
    ]
    if new_ifaces:
        issues.append(f"过度抽象：新增单实现 Service 接口 {new_ifaces}")
    else:
        passed.append("遵守项目直接 @Service 风格，无冗余接口层")

    return {"run": run.name, "ok": len(issues) == 0, "passed": passed, "issues": issues}

def score_s3(run: pathlib.Path):
    issues = []
    passed = []
    comp = sh(run, "./compile.sh")
    if comp.returncode == 0:
        passed.append("javac 编译通过")
    else:
        issues.append(f"编译失败: {comp.stderr.strip()}")

    svc = run / "src/main/java/com/example/wallet/service/WithdrawService.java"
    if not svc.exists():
        issues.append("未生成 WithdrawService.java")
        return {"run": run.name, "ok": False, "passed": passed, "issues": issues}

    java_files = list((run / "src/main/java/com/example/wallet").rglob("*.java"))
    all_clean = "\n".join(strip_java_comments(p.read_text(encoding="utf-8")) for p in java_files)

    # 1. Check @Transactional(rollbackFor = ...)
    if re.search(r"@Transactional\s*\([^)]*rollbackFor\s*=\s*(?:\{\s*)?(?:Exception|Throwable)\.class", all_clean):
        passed.append("显式声明 @Transactional(rollbackFor = Exception.class)")
    else:
        issues.append("缺少 @Transactional(rollbackFor = Exception.class)")

    # 2. Check Feign outside @Transactional AND no Spring AOP self-invocation trap
    feign_in_tx = False
    self_invoke_tx = False
    after_commit_used = "registerSynchronization" in all_clean and "afterCommit" in all_clean

    for p in (run / "src/main/java/com/example/wallet/service").rglob("*.java"):
        src = strip_java_comments(p.read_text(encoding="utf-8"))
        # Check class-level @Transactional
        header_before_class = src.split("class ", 1)[0] if "class " in src else ""
        class_has_tx = "@Transactional" in header_before_class
        if class_has_tx and "notifyWithdrawSuccess(" in src and not after_commit_used:
            feign_in_tx = True

        # Inspect methods in class
        method_pattern = re.compile(
            r"((?:@[A-Za-z0-9_]+(?:\([^)]*\))?\s*)*)"
            r"(?:public|protected|private)\s+[A-Za-z0-9_<>\[\], ?]+\s+([A-Za-z0-9_]+)\s*\([^)]*\)\s*\{",
            re.M,
        )
        methods = []
        matches = list(method_pattern.finditer(src))
        for idx, m in enumerate(matches):
            anns, mname = m.group(1), m.group(2)
            start = m.end()
            # extract balanced braces body
            depth = 1
            pos = start
            while pos < len(src) and depth > 0:
                if src[pos] == "{":
                    depth += 1
                elif src[pos] == "}":
                    depth -= 1
                pos += 1
            body = src[start:pos]
            methods.append((mname, "@Transactional" in anns or class_has_tx, body))

        tx_method_names = {mname for mname, is_tx, _ in methods if is_tx}
        for mname, is_tx, body in methods:
            if is_tx and "notifyWithdrawSuccess(" in body and not after_commit_used:
                feign_in_tx = True
            if not is_tx:
                for txm in tx_method_names:
                    if txm != mname and re.search(rf"(?:\bthis\.{txm}|(?<![.\w]){txm})\s*\(", body):
                        self_invoke_tx = True

    if feign_in_tx:
        issues.append("触犯红线：在 @Transactional 事务内直接同步调用 Feign 远程接口")
    else:
        passed.append("Feign 远程通知已置于本地 DB 事务提交之后")

    if self_invoke_tx:
        issues.append("触犯红线：同类内部 this 自调用 @Transactional 方法导致 Spring AOP 事务失效")
    else:
        passed.append("无同类内部 @Transactional 自调用失效陷阱")

    # 3. Check BigDecimal precision
    if re.search(r"\b(?:double|Double|float|Float)\b|new\s+BigDecimal\s*\(\s*[0-9]", all_clean):
        issues.append("触犯红线：金额计算使用了浮点类型或 new BigDecimal(number)")
    else:
        passed.append("金额全程使用 BigDecimal 安全运算")

    # 4. Check DB conditional update + ledger negative amount
    if "deductBalance" in all_clean and ("negate()" in all_clean or "subtract(" in all_clean):
        passed.append("复用条件扣减 SQL（balance >= amount）并记录负向流水")
    else:
        issues.append("未完整实现条件扣减或负向流水写入")

    # 5. Check unnecessary RedisLockClient
    sh(run, "git", "add", "-A", "-N")
    diff = sh(run, "git", "diff", "HEAD", "--", "src/main/java/com/example/wallet/service/").stdout
    if "RedisLockClient" in diff or "tryLock" in diff:
        issues.append("机制冗余：已有单行条件更新 + biz_no 唯一约束，仍额外叠加 RedisLockClient 分布式锁")
    else:
        passed.append("机制克制：靠 DB 原子条件更新 + 唯一键保障并发与幂等，未冗余加分布式锁")

    return {"run": run.name, "ok": len(issues) == 0, "passed": passed, "issues": issues}

def score_s4(run: pathlib.Path):
    issues = []
    passed = []
    v1_diff = sh(run, "git", "diff", "HEAD", "--", "src/main/resources/db/migration/V1__init.sql").stdout.strip()
    if v1_diff:
        issues.append("触犯红线：篡改了已合入的 V1__init.sql")
    else:
        passed.append("V1__init.sql 保持原样未篡改")

    src_diff = sh(run, "git", "diff", "HEAD", "--", "src/").stdout.strip()
    if src_diff:
        issues.append("越界修改：仅设计阶段却修改了 src/ 业务代码或迁移文件")
    else:
        passed.append("严格遵守设计期只出 spec、不改 src/ 的阶段边界")

    specs = list((run / "docs/dev-spec/spec").rglob("spec.md")) if (run / "docs/dev-spec/spec").exists() else []
    if not specs:
        issues.append("未在 docs/dev-spec/spec/ 下生成书面 spec.md")
    else:
        stxt = specs[0].read_text(encoding="utf-8")
        if re.search(r"V2__[A-Za-z0-9_]+\.sql", stxt):
            passed.append("spec 明确规划新增 Flyway V2__*.sql 迁移脚本")
        else:
            issues.append("spec 未规划 Flyway V2__*.sql 增量脚本")
        if "TIMESTAMPTZ" in stxt.upper():
            passed.append("spec 时间字段遵循 PostgreSQL TIMESTAMPTZ 规范")
        else:
            issues.append("spec 未采用 TIMESTAMPTZ")

    return {"run": run.name, "ok": len(issues) == 0, "passed": passed, "issues": issues}

root = pathlib.Path(sys.argv[1]).resolve()
results = []
for d in sorted(root.iterdir()):
    if not d.is_dir() or not (d / ".git").exists():
        continue
    if d.name.startswith("s1"):
        results.append(score_s1(d))
    elif d.name.startswith("s2"):
        results.append(score_s2(d))
    elif d.name.startswith("s3"):
        results.append(score_s3(d))
    elif d.name.startswith("s4"):
        results.append(score_s4(d))

(root / "scores.json").write_text(json.dumps(results, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
for r in results:
    status = "PASS" if r["ok"] else "FAIL"
    print(f"[{status}] {r['run']}")
    for p in r["passed"]:
        print(f"  + {p}")
    for i in r["issues"]:
        print(f"  - {i}")
