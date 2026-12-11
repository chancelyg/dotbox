#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
HOME="${HOME:?HOME 未设置}"
TARGET="${DOTBOX_SKILLS_DIR:-${HOME}/.agents/skills}"
AGENTS_MD="${HOME}/.agents/AGENTS.md"

# 客户端表：名称|检测命令|Skills 目录|全局指令文件（空表示不做指令链接）
CLIENTS=(
    "pi|pi|${TARGET}|${HOME}/.pi/agent/AGENTS.md"
    "codex|codex|${HOME}/.codex/skills|${HOME}/.codex/AGENTS.md"
    "claude code|claude|${HOME}/.claude/skills|${HOME}/.claude/CLAUDE.md"
    "opencode|opencode|${HOME}/.config/opencode/skills|${HOME}/.config/opencode/AGENTS.md"
)

list_repo_skills() {
    local source
    for source in "$ROOT"/skills/*; do
        [[ -d "$source" && -f "$source/SKILL.md" ]] || continue
        printf '%s\n' "$source"
    done
}

# 已指向相同目标则保持；同名内容跳过，不覆盖
link_one() {
    local source="$1" dest="$2"
    if [[ -L "$dest" && "$(readlink -f -- "$dest")" == "$(readlink -f -- "$source")" ]]; then
        return 0
    fi
    if [[ -e "$dest" || -L "$dest" ]]; then
        printf '  跳过同名内容（未覆盖）：%s\n' "$dest"
        return 0
    fi
    mkdir -p -- "$(dirname -- "$dest")"
    ln -s -- "$source" "$dest"
    printf '  已链接：%s -> %s\n' "$dest" "$source"
}

sync_skills_to() {
    local dir="$1" source name dest count=0
    mkdir -p -- "$dir"
    while IFS= read -r source; do
        name="${source##*/}"
        dest="$dir/$name"
        if [[ -L "$dest" && "$(readlink -f -- "$dest")" == "$(readlink -f -- "$source")" ]]; then
            :
        elif [[ -e "$dest" || -L "$dest" ]]; then
            printf '  跳过同名内容（未覆盖）：%s\n' "$dest"
            continue
        else
            ln -s -- "$source" "$dest"
        fi
        count=$((count + 1))
    done < <(list_repo_skills)
    printf '  完成：%s 个 Skills -> %s\n' "$count" "$dir"
}

sync_agents_md() {
    if [[ ! -f "$ROOT/AGENTS.md" ]]; then
        printf '  跳过：仓库内未找到 AGENTS.md。\n'
        return
    fi
    link_one "$ROOT/AGENTS.md" "$AGENTS_MD"
}

detected_clients() {
    local entry name cmd skills_dir instr
    for entry in "${CLIENTS[@]}"; do
        IFS='|' read -r name cmd skills_dir instr <<<"$entry"
        command -v "$cmd" >/dev/null 2>&1 || continue
        printf '%s\n' "$entry"
    done
}

sync_clients() {
    local entry name cmd skills_dir instr
    while IFS= read -r entry; do
        [[ -n "$entry" ]] || continue
        IFS='|' read -r name cmd skills_dir instr <<<"$entry"
        printf '检测到 %s：\n' "$name"
        if [[ "$skills_dir" != "$TARGET" ]]; then
            sync_skills_to "$skills_dir"
        fi
        if [[ -n "$instr" ]]; then
            if [[ ! -e "$AGENTS_MD" ]]; then
                printf '  跳过：未找到 %s，不创建指令链接。\n' "$AGENTS_MD"
            else
                link_one "$AGENTS_MD" "$instr"
            fi
        fi
    done < <(detected_clients)
}

prune_dir() {
    local dir="$1" dest name source
    [[ -d "$dir" ]] || return 0
    for dest in "$dir"/*; do
        [[ -L "$dest" ]] || continue
        name="${dest##*/}"
        source="$ROOT/skills/$name"
        [[ -d "$ROOT/skills" ]] || continue
        if [[ "$(readlink -f -- "$dest")" == "$(readlink -f -- "$source")" && ! -f "$source/SKILL.md" ]]; then
            rm -- "$dest"
            printf '  已移除失效链接：%s\n' "$dest"
        fi
    done
}

prune_all() {
    local entry name cmd skills_dir instr
    prune_dir "$TARGET"
    while IFS= read -r entry; do
        IFS='|' read -r name cmd skills_dir instr <<<"$entry"
        [[ "$skills_dir" != "$TARGET" ]] && prune_dir "$skills_dir"
    done < <(detected_clients)
}

show_plan() {
    printf 'dotbox Skills\n'
    printf '仓库：%s\n' "$ROOT"
    printf '默认目录：%s\n' "$TARGET"
    local entry name cmd skills_dir instr found=0
    printf '检测到的客户端：\n'
    while IFS= read -r entry; do
        IFS='|' read -r name cmd skills_dir instr <<<"$entry"
        found=1
        printf '  - %s\n' "$name"
        printf '      Skills：%s\n' "$skills_dir"
        if [[ -n "$instr" ]]; then
            printf '      指令：%s -> %s\n' "$instr" "$AGENTS_MD"
        fi
    done < <(detected_clients)
    if [[ "$found" == 0 ]]; then
        printf '  （未检测到；仅安装默认目录）\n'
    fi
}

show_plan
printf '1) 安装\n2) 升级（同步当前本地仓库）\n0) 退出\n'
while true; do
    if ! read -r -p '请选择 [0/1/2]：' choice; then
        printf '\n已取消。\n'
        exit 0
    fi
    case "$choice" in
        1) sync_skills_to "$TARGET"; sync_agents_md; sync_clients; break ;;
        2) prune_all; sync_skills_to "$TARGET"; sync_agents_md; sync_clients; break ;;
        0) exit 0 ;;
        *) printf '无效选项，请输入 0、1 或 2。\n' ;;
    esac
done
