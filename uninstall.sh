#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
HOME="${HOME:?HOME 未设置}"
TARGET="${DOTBOX_SKILLS_DIR:-${HOME}/.agents/skills}"
AGENTS_MD="${HOME}/.agents/AGENTS.md"

# 与 install.sh 保持一致：名称|检测命令|Skills 目录|全局指令文件
CLIENTS=(
    "pi|pi|${TARGET}|${HOME}/.pi/agent/AGENTS.md"
    "codex|codex|${HOME}/.codex/skills|${HOME}/.codex/AGENTS.md"
    "claude code|claude|${HOME}/.claude/skills|${HOME}/.claude/CLAUDE.md"
    "opencode|opencode|${HOME}/.config/opencode/skills|${HOME}/.config/opencode/AGENTS.md"
)

uninstall_dir() {
    local dir="$1" dest name source count=0
    [[ -d "$dir" ]] || return 0
    for dest in "$dir"/*; do
        [[ -L "$dest" ]] || continue
        name="${dest##*/}"
        source="$ROOT/skills/$name"
        [[ -d "$ROOT/skills" ]] || continue
        if [[ "$(readlink -f -- "$dest")" == "$(readlink -f -- "$source")" ]]; then
            rm -- "$dest"
            printf '  已卸载：%s\n' "$name"
            count=$((count + 1))
        fi
    done
    printf '  完成：卸载 %s 个链接（%s）；其他内容保持不变。\n' "$count" "$dir"
}

uninstall_agents_md() {
    if [[ -L "$AGENTS_MD" && "$(readlink -f -- "$AGENTS_MD")" == "$(readlink -f -- "$ROOT/AGENTS.md")" ]]; then
        rm -- "$AGENTS_MD"
        printf '已卸载：%s\n' "$AGENTS_MD"
    fi
}

detected_clients() {
    local entry name cmd skills_dir instr
    for entry in "${CLIENTS[@]}"; do
        IFS='|' read -r name cmd skills_dir instr <<<"$entry"
        command -v "$cmd" >/dev/null 2>&1 || continue
        printf '%s\n' "$entry"
    done
}

uninstall_clients() {
    local entry name cmd skills_dir instr
    while IFS= read -r entry; do
        IFS='|' read -r name cmd skills_dir instr <<<"$entry"
        printf '检测到 %s：\n' "$name"
        if [[ "$skills_dir" != "$TARGET" ]]; then
            uninstall_dir "$skills_dir"
        fi
        if [[ -n "$instr" && -L "$instr" && "$(readlink -f -- "$instr")" == "$(readlink -f -- "$AGENTS_MD")" ]]; then
            rm -- "$instr"
            printf '  已卸载：%s\n' "$instr"
        fi
    done < <(detected_clients)
}

uninstall_all() {
    uninstall_dir "$TARGET"
    uninstall_agents_md
    uninstall_clients
}

printf 'dotbox 卸载\n默认目录：%s\n' "$TARGET"
printf '1) 卸载默认目录 Skills\n2) 全部卸载（含各客户端适配链接）\n0) 退出\n'
while true; do
    if ! read -r -p '请选择 [0/1/2]：' choice; then
        printf '\n已取消。\n'
        exit 0
    fi
    case "$choice" in
        1|2)
            if ! read -r -p '确认卸载？[y/N]：' confirm; then
                printf '\n已取消。\n'
                exit 0
            fi
            case "$confirm" in
                y|Y|yes|YES)
                    if [[ "$choice" == 1 ]]; then
                        uninstall_dir "$TARGET"
                    else
                        uninstall_all
                    fi
                    ;;
                *) printf '已取消。\n' ;;
            esac
            break
            ;;
        0) exit 0 ;;
        *) printf '无效选项，请输入 0、1 或 2。\n' ;;
    esac
done
