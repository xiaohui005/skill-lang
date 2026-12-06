#!/usr/bin/env bash
# 全局安装 / 卸载 z-skills（独立 z-* 命名空间，增量注册不覆盖其他已装技能）：
#   - ~/.z-skills -> 本目录
#   - ~/.claude/skills/z-* & ~/.codex/skills/z-* -> skills/z-*
#   - ~/.gemini/config/skills.json 追加 z-skills 条目（保留原有条目）
set -euo pipefail

REPO="$(cd "$(dirname "$0")" && pwd)"
TARGETS=("$HOME/.claude/skills" "$HOME/.codex/skills")
AGY_SKILLS_JSON="$HOME/.gemini/config/skills.json"
MODE="${1:-install}"
SKILLS=("z-init" "z-spec" "z-execute" "z-debug" "z-explore" "z-deploy")

link_item() {
  local src="$1" dst="$2"
  if [ -L "$dst" ]; then
    ln -sfn "$src" "$dst"
  elif [ -e "$dst" ]; then
    echo "跳过：$dst 已存在且非软链接" >&2
    return
  else
    ln -s "$src" "$dst"
  fi
  echo "已链接：$dst -> $src"
}

unlink_if_ours() {
  local dst="$1"
  if [ -L "$dst" ] && [[ "$(readlink "$dst")" == "$REPO"* ]]; then
    rm "$dst" && echo "已移除：$dst"
  fi
}

case "$MODE" in
  install)
    for s in "${SKILLS[@]}"; do
      ln -sfn "../../conventions" "$REPO/skills/$s/conventions"
      ln -sfn "../../knowledge" "$REPO/skills/$s/knowledge"
    done
    link_item "$REPO" "$HOME/.z-skills"
    for t in "${TARGETS[@]}"; do
      mkdir -p "$t"
      for s in "${SKILLS[@]}"; do
        link_item "$REPO/skills/$s" "$t/$s"
      done
    done
    if [ -d "$(dirname "$AGY_SKILLS_JSON")" ]; then
      python3 - "$AGY_SKILLS_JSON" "$HOME/.z-skills/skills" <<'PY'
import json, sys
from pathlib import Path

cfg_path = Path(sys.argv[1])
z_path = sys.argv[2]
data = {"entries": []}
if cfg_path.exists():
    data = json.loads(cfg_path.read_text(encoding="utf-8"))
entries = [e for e in data.get("entries", []) if "z-skills" not in e.get("path", "")]
entries.append({
    "path": z_path,
    "include_only": ["z-init", "z-spec", "z-execute", "z-debug", "z-explore", "z-deploy"]
})
data["entries"] = entries
cfg_path.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
print(f"已更新：{cfg_path}")
PY
    fi
    ;;
  --uninstall)
    for t in "${TARGETS[@]}"; do
      for s in "${SKILLS[@]}"; do
        unlink_if_ours "$t/$s"
      done
    done
    if [ -L "$HOME/.z-skills" ] && [[ "$(readlink "$HOME/.z-skills")" == "$REPO"* ]]; then
      rm "$HOME/.z-skills" && echo "已移除：$HOME/.z-skills"
    fi
    if [ -f "$AGY_SKILLS_JSON" ]; then
      python3 - "$AGY_SKILLS_JSON" <<'PY'
import json, sys
from pathlib import Path

cfg_path = Path(sys.argv[1])
data = json.loads(cfg_path.read_text(encoding="utf-8"))
data["entries"] = [e for e in data.get("entries", []) if "z-skills" not in e.get("path", "")]
cfg_path.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
print(f"已从 {cfg_path} 移除 z-skills 条目")
PY
    fi
    ;;
  *)
    echo "未知参数：$MODE" >&2
    exit 2
    ;;
esac
