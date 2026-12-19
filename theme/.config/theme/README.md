theme — 终端与 TUI 配色统一切换

  真源: ~/.config/theme/<名字>/         （本 stow 包，按 App 一份颜色文件）
  指针: ~/.config/theme/current -> 名字  （本机软链，apply.sh 维护）

每个主题目录里的文件：
  alacritty.yml       被 ~/.config/alacritty/alacritty.yml import（default 留空 = 不覆盖）
  tmux.conf           被 ~/.config/tmux/.tmux.conf source
  pi.json             pi 主题（name 固定为 "current"，经 themes 目录加载）
  gnome-terminal.conf 供 apply.sh 写 gsettings 的数据
  codex.conf          供 zsh 的 codex 包装函数读取（CODEX_THEME=<内置主题名>）
  herdr.toml          由 apply-herdr.sh 与 config 包中的 Herdr 底文件合并为本机 config.toml

用法：theme [名字|current]

theme 管可变的色，config 管不变的底

维护指南（给 agent）：仓库根 AGENTS.md
