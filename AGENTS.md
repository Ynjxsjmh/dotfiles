# AGENTS.md

> Dotfiles（GNU Stow）。这是给在本仓库工作的 agent 的约定与设计说明。
> 用户可读的安装说明见 `README.org`；主题系统速查见 `theme/.config/theme/README.md`。

## 仓库与安装

- **包 = 顶层目录，内部路径镜像 `$HOME`**（`etc` 镜像 `/`）。
  例：`config/.config/alacritty/alacritty.yml` → `~/.config/alacritty/alacritty.yml`。
- 包：`home`、`config`、`config-arch` / `config-debian`（按发行版）、`theme`、`etc`（→`/`）、`etc-arch`。
- 安装/生效：`./bootstrap.sh` 内部执行 `stow --no-folding`。**永远带 `--no-folding`**。
  已链接文件的内容修改直接生效；新增文件用 `stow --no-folding --stow -d . -t "$HOME" <包>` 链接，不用 `-R`。

## 核心设计：变 vs 不变

一份 App 配置拆成两层，判据只有一条：**这个设置会不会随配色主题整体切换？**

- **会 → 色，放 `theme` 包**：`theme/.config/theme/<主题>/<app>.<ext>`，只放颜色和主题选择。
- **不会 → 底，放 `config` 包**：`config/.config/<app>/...`，字体、键位、行为、provider 等手写设置。

优先用 App 自己的 include 机制合并两层；没有 include 时由 `apply.sh` 生成运行配置，或用启动包装函数传入主题。
`stow` 只做静态软链，**从不合并文件**。
唯一指针是 `~/.config/theme/current -> <主题>`，由 `theme`（`apply.sh`）维护，**不进 git**。

由此得到三条维护直觉：

- 切主题 = 重指这一个软链，再让 `apply.sh` 更新没有 include 的 App。
- 改非配色设置 = 只改 `config` 包一份，所有主题共享。
- 微调某 App 某主题的颜色 = 只改 `theme/.config/theme/<主题>/<app>.*`。

## 各 App 接入

| App | 底（`config` 包） | 色（`theme/<主题>/`） | 合并方式 | 重载 |
|---|---|---|---|---|
| alacritty | `config/.config/alacritty/alacritty.yml`（`import` + 非配色） | `alacritty.yml`（`colors:`） | 主配置 `import: [~/.config/theme/current/alacritty.yml]` | live reload（`apply.sh` touch 主配置） |
| tmux | `config/.config/tmux/.tmux.conf` | `tmux.conf` | `source-file ${HOME}/.config/theme/current/tmux.conf` | `tmux source-file` |
| pi | `config/.config/pi/keybindings.json`、`config/.config/pi/extensions/` | `pi.json`（`name` 必须是 `"current"`） | `~/.config/pi/settings.json` 里 `theme:"current"` + `themes:["~/.config/theme/current"]` | pi 热重载 / 重启 |
| codex | `config/.config/codex/dotfiles.config.toml`（profile，运行时 `config.toml` 不 stow） | `codex.conf`（`CODEX_THEME=<内置主题名>`） | zsh `codex()` 读 `~/.config/theme/current/codex.conf` → `codex --profile dotfiles -c tui.theme="..."` | 重启 codex |
| gnome-terminal | 无文件（gsettings） | `gnome-terminal.conf`（`GT_BG/GT_FG/GT_PALETTE` 或 `GT_USE_THEME_COLORS`） | `apply.sh` 写 gsettings | 新开窗口 |
| herdr | `config/.config/herdr/dotfiles.config.toml`（受管非主题配置；运行时 `config.toml` 不 stow） | `herdr.toml`（`[theme]` 和颜色） | `apply-herdr.sh` 用底和色生成运行配置 | `herdr server reload-config`；已连接客户端可在菜单点 `reload config` |
| mpv | `config/.config/mpv/{mpv.conf,input.conf,scripts/}`（设置 + 键位 + 脚本） | 无（mpv 不参与主题切换） | — | 重启 mpv |

- **环境变量**在 `home/.profile`：`CODEX_HOME="$HOME/.config/codex"`、`PI_CODING_AGENT_DIR="$HOME/.config/pi"`
  —— 让这两个 App 的配置也落在 `~/.config`，`~` 下不再有 `.codex` / `.pi`。
- **缺色文件是合法状态**：主题目录里没有某 App 的色文件（例如 `default/` 没有 `codex.conf`）= 该 App 用默认/不覆盖。

## 不变式

1. `theme/` 里只放颜色和主题选择，任何键位、行为、provider 等设置都不许进。
2. 非配色设置只在 `config` 包出现一次。
3. **App 会回写的文件不进 stow**：pi 的 `settings.json` / `auth.json` / `sessions/` / `models.json` / `git/`（以及 herdr 集成装进 `extensions/` 的 `herdr-agent-state.ts`）；
   codex 的运行时 `config.toml`、`auth.json`、`*.sqlite*`、`sessions`、`history.jsonl`；herdr 的运行时 `config.toml` 和会话状态。只 stow 手写的底。
4. `~/.config/theme/current` 是唯一的本机可变指针，脚本维护，**不进 git**。
5. 主题操作后 `git -C ~/dotfiles status --short` 不应出现**新**的生成物。

## 维护任务

**加一个主题**

```bash
cp -r theme/.config/theme/solarized-light theme/.config/theme/<新名>
# 改 theme/.config/theme/<新名>/{alacritty.yml,tmux.conf,pi.json,gnome-terminal.conf,herdr.toml}
# 需要就加 codex.conf（CODEX_THEME=<codex 内置主题名>）；不需要就不建
theme <新名>
```

**微调某 App 的颜色**：改 `theme/.config/theme/<主题>/<app>.*` → 重跑 `theme <主题>`（或对应 reload）。

**改非配色设置**：改 `config/.config/<app>/...`。已链接文件直接生效；新增文件用 `stow --no-folding --stow` 链接。Herdr 的底文件改动还需重跑 `theme <当前主题>`。

**加一个 App**

1. `config` 包里放它的底；有 include 的 App 在主配置里指向 `~/.config/theme/current/...`。
2. 每个主题目录放该 App 的色文件（颜色和主题选择）。
3. 没有 include 机制时：在 `apply.sh` 调用独立的 App 脚本，或像 codex 那样加 zsh 包装函数。会回写的运行配置不能 stow。
4. 在「各 App 接入」表补一行。

## 验证

```bash
bash -n theme/.config/theme/apply.sh theme/.config/theme/apply-herdr.sh
shellcheck theme/.config/theme/apply.sh theme/.config/theme/apply-herdr.sh
stow --no-folding -nv -d . -t "$HOME" config theme   # 预览
theme; theme current                           # 列主题 / 打印当前
theme <某主题>                                 # 切换后确认各 App 生效
git -C ~/dotfiles status --short               # 期望：无新增生成物
```

## 坑

- **必须 `--no-folding`**：`~/.config/theme` 要建成「真目录 + 逐文件软链」，`current` 才能和 stow 的软链共存。
- **App 会回写运行配置**：codex 的 `~/.config/codex/config.toml` 和 herdr 的 `~/.config/herdr/config.toml` 保持为本机文件。不要把它们 stow 进仓库。
  codex 以 `--profile dotfiles` 加载时，本次运行的 user config 就是被 stow 的 `dotfiles.config.toml`，**所有**持久化配置写入都会落到它（hook trust 只是其中一种）；当前 trust 放在本机 `config.toml` 里，哈希变化（如 herdr 重装集成后）codex 会重新写 profile，`git checkout` 掉即可。详见 `config/.config/codex/dotfiles.config.toml` 末尾的排查说明。
- **herdr 集成安装会写 App 目录**：herdr 集成界面按回车 = `integration install`，会给 pi 写 `~/.config/pi/extensions/herdr-agent-state.ts`、给 codex 写 `hooks.json` + `herdr-agent-state.sh`。若对应目录被 stow 折叠成整目录软链，文件会直接落进仓库。所以 `~/.config/pi/extensions` 等可能被 App 写入的目录必须是「真目录 + 逐文件软链」（`--no-folding`）。
- **Herdr 设置菜单会写本机配置**：下次切主题时，`apply-herdr.sh` 用 dotfiles 的底和色覆盖本机配置。要保留菜单里的设置，先同步到 `config/.config/herdr/dotfiles.config.toml`；配色改动同步到对应主题的 `herdr.toml`。
- **codex 是 standalone 安装**：`~/.local/bin/codex` 与 `~/.config/codex/packages/standalone/current` 是指向绝对路径的软链；改 `CODEX_HOME` / 搬目录后要同步修（`current` 用相对链）。
- **`~/.config/pi`、`~/.config/codex` 是混合目录**：既有 stow 的底文件（软链），也有 App 运行时状态（真实文件）；stow 只碰 repo 里存在的路径。
- **GNU Stow 2.3.1** 在 `~` 下有无关软链（如 `.understand-anything`）时会打印 `BUG in find_stowed_path?`，无碍；`bootstrap.sh` 因此用普通 stow + 冲突备份，而不是 `--restow`。
- **gnome-terminal 没有配置文件**：颜色只能写 gsettings；已开窗口不立即变，需新开。
- **重载语义**：alacritty / pi 自动，tmux 由 `apply.sh` source，codex 需重启，gnome-terminal 需新窗口；herdr 服务由 `apply-herdr.sh` 重载，已连接客户端可在菜单点 `reload config`。
