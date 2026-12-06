#!/usr/bin/env bash
# 在指定工作区（默认上级目录）挂载 z-skills，全部使用相对路径以便项目迁移或共享。
# 用法：./install-workspace.sh [workspace_dir]
#       ./install-workspace.sh --uninstall [workspace_dir]
set -euo pipefail

SKILL_ROOT="$(cd "$(dirname "$0")" && pwd)"
MODE="install"
if [ "${1:-}" = "--uninstall" ]; then
  MODE="uninstall"
  shift
fi
WORKSPACE_ROOT="$(cd "${1:-$SKILL_ROOT/..}" && pwd)"
SKILLS=("z-init" "z-spec" "z-execute" "z-debug" "z-explore" "z-deploy")

REL_TO_WS="$(python3 -c 'import os,sys; print(os.path.relpath(sys.argv[1], sys.argv[2]))' "$SKILL_ROOT/skills" "$WORKSPACE_ROOT")"

link_rel() {
  local target_dir="$1" skill_name="$2"
  mkdir -p "$target_dir"
  local rel_src
  rel_src="$(python3 -c 'import os,sys; print(os.path.relpath(sys.argv[1], sys.argv[2]))' "$SKILL_ROOT/skills/$skill_name" "$target_dir")"
  local dst="$target_dir/$skill_name"
  if [ -L "$dst" ]; then
    ln -sfn "$rel_src" "$dst"
  elif [ -e "$dst" ]; then
    echo "跳过：$dst 已存在且非软链接" >&2
    return
  else
    ln -s "$rel_src" "$dst"
  fi
  echo "已链接：$dst -> $rel_src"
}

case "$MODE" in
  install)
    for s in "${SKILLS[@]}"; do
      ln -sfn "../../conventions" "$SKILL_ROOT/skills/$s/conventions"
      ln -sfn "../../knowledge" "$SKILL_ROOT/skills/$s/knowledge"
    done
    mkdir -p "$WORKSPACE_ROOT/.agents"
    cat > "$WORKSPACE_ROOT/.agents/skills.json" <<JSON
{
  "entries": [
    {
      "path": "$REL_TO_WS",
      "include_only": ["z-init", "z-spec", "z-execute", "z-debug", "z-explore", "z-deploy"]
    }
  ]
}
JSON
    echo "已写入：$WORKSPACE_ROOT/.agents/skills.json (path=$REL_TO_WS)"
    for s in "${SKILLS[@]}"; do
      link_rel "$WORKSPACE_ROOT/.agents/skills" "$s"
      link_rel "$WORKSPACE_ROOT/.claude/skills" "$s"
    done
    ;;
  uninstall)
    for s in "${SKILLS[@]}"; do
      for target_dir in "$WORKSPACE_ROOT/.agents/skills" "$WORKSPACE_ROOT/.claude/skills"; do
        dst="$target_dir/$s"
        if [ -L "$dst" ]; then
          rm "$dst" && echo "已移除：$dst"
        fi
      done
    done
    rm -f "$WORKSPACE_ROOT/.agents/skills.json" && echo "已移除：$WORKSPACE_ROOT/.agents/skills.json"
    ;;
esac
