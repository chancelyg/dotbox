# dotbox

dotbox 维护客户端无关的 AI Agent Skills。默认只安装到 `~/.agents/skills`；同时检测 pi、codex、claude code、opencode，检测到哪些就为哪些创建适配链接，并在开头列出检测结果与链接目标。

适配内容：各客户端的 Skills 目录软链接到本仓库；`~/.agents/AGENTS.md` 软链接到仓库 `AGENTS.md`（全局指令），各客户端的原生指令文件（pi：`~/.pi/agent/AGENTS.md`，codex：`~/.codex/AGENTS.md`，claude：`~/.claude/CLAUDE.md`，opencode：`~/.config/opencode/AGENTS.md`）再软链接到 `~/.agents/AGENTS.md`。所有链接同名即跳，不覆盖。

## 内容

| 路径 | 用途 |
| --- | --- |
| [`skills/`](skills/) | 共享工作方法与专项技能 |
| [`install.sh`](install.sh) | 交互式安装、升级 Skills |
| [`uninstall.sh`](uninstall.sh) | 交互式卸载 |
| [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md)、[`LICENSES/`](LICENSES/) | 第三方来源与许可 |

## 安装与卸载

在本地克隆中运行（需要 Bash）：

```bash
./install.sh
# 1：安装；2：升级；0：退出

./uninstall.sh
# 1：卸载 Skills；2：全部卸载；0：退出
```

默认将包含 `SKILL.md` 的技能目录软链接到 `~/.agents/skills`，同名个人目录或其他链接会跳过，不会覆盖。可通过 `DOTBOX_SKILLS_DIR` 指定该默认目录；安装、升级、卸载时需使用同一目录。客户端适配链接不受此变量影响，仍指向各客户端原生目录。

升级同步**当前本地仓库**，补充新技能并移除已删除技能的链接，不自动拉取远程代码。已有链接实时反映仓库内容；需要远程更新时先自行更新仓库，再选择升级。

卸载需确认。“卸载 Skills”只处理默认目录；“全部卸载”另移除各客户端目录中指向本仓库的 Skills 链接、指向 `~/.agents/AGENTS.md` 的原生指令文件链接，以及指向仓库 `AGENTS.md` 的 `~/.agents/AGENTS.md`。只删指向本仓库的链接，不删源文件、目标目录或个人内容。请勿在卸载前移动或删除本地仓库，否则需手动清理旧链接。

## 使用与维护

按所用客户端的原生机制发现或注册 Skills；客户端若不扫描默认目录，请指定合适的安装目录。更新后由客户端重新加载；文件可读不代表已加载或模型行为已经验证。

Skills 是按需加载的工作方法，不定义独立代理，也不改变工具权限。个人配置、凭证和机器状态不进入本仓库。
