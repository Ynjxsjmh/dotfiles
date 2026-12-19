#!/usr/bin/env bash
# theme — 统一切换终端与 TUI 的配色。
#
#   真源: ~/.config/theme/<名字>/         （stow 软链，按 App 一份颜色文件）
#   指针: ~/.config/theme/current -> 名字  （本机软链，本脚本维护）
#
# 用法:
#   theme                列出主题 + 当前
#   theme <名字>         切换
#   theme current        打印当前主题名
set -euo pipefail

root="${XDG_CONFIG_HOME:-$HOME/.config}/theme"

list_themes() {
  local d
  for d in "$root"/*/; do
    [[ -d "$d" ]] || continue
    d=$(basename "$d")
    [[ "$d" == current ]] && continue
    printf '%s\n' "$d"
  done
}

current_theme() {
  [[ -e "$root/current" || -L "$root/current" ]] || return 0
  basename "$(readlink -f -- "$root/current")"
}

hex_to_rgb() { printf 'rgb(%d,%d,%d)' "0x${1:1:2}" "0x${1:3:2}" "0x${1:5:2}"; }

gt_profile_path() {
  local uuid
  command -v gsettings >/dev/null 2>&1 || return 1
  uuid=$(gsettings get org.gnome.Terminal.ProfilesList default 2>/dev/null | tr -d "'")
  [[ -n "$uuid" ]] || return 1
  printf 'org.gnome.Terminal.Legacy.Profile:/org/gnome/terminal/legacy/profiles:/:%s/' "$uuid"
}

# gnome-terminal 没有配置文件：颜色只能写进当前 profile 的 gsettings 键。
apply_gnome_terminal() {
  local path
  path=$(gt_profile_path) || return 0

  if [[ "${GT_USE_THEME_COLORS:-false}" == true ]]; then
    gsettings set   "$path" use-theme-colors true
    gsettings reset "$path" palette
    gsettings reset "$path" background-color
    gsettings reset "$path" foreground-color
    return 0
  fi

  local palette='[' sep='' c
  for c in "${GT_PALETTE[@]}"; do
    palette+="${sep}'${c}'"
    sep=', '
  done
  palette+=']'

  gsettings set "$path" use-theme-colors false
  gsettings set "$path" background-color "$(hex_to_rgb "$GT_BG")"
  gsettings set "$path" foreground-color "$(hex_to_rgb "$GT_FG")"
  gsettings set "$path" palette "$palette"
}

reload_tmux() {
  [[ -n "${TMUX:-}" ]] || return 0
  tmux source-file "$root/current/tmux.conf" 2>/dev/null || true
}

reload_alacritty() {
  # 主配置里只有 import；重指 current 后 touch 一下触发 live reload。
  if [[ -e "$HOME/.config/alacritty/alacritty.yml" ]]; then
    touch "$HOME/.config/alacritty/alacritty.yml" || true
  fi
}

case "${1:-}" in
  ''|list|-l|--list)
    echo "可用主题:"
    list_themes | sed 's/^/  /'
    echo "当前: $(current_theme)"
    exit 0
    ;;
  current)
    current_theme
    exit 0
    ;;
esac

name="$1"
if [[ ! -d "$root/$name" ]]; then
  echo "未知主题: $name" >&2
  echo "可用: $(list_themes | tr '\n' ' ')" >&2
  exit 1
fi

# 1) 切换指针：支持按当前主题查找各 App 的颜色文件
ln -sfn "$name" "$root/current"

# 2) gnome-terminal：没有 include，只能写 gsettings
if [[ -f "$root/$name/gnome-terminal.conf" ]]; then
  unset GT_USE_THEME_COLORS GT_BG GT_FG GT_PALETTE
  # shellcheck disable=SC1090
  source "$root/$name/gnome-terminal.conf"
  apply_gnome_terminal
fi

"$(dirname "${BASH_SOURCE[0]}")/apply-herdr.sh" "$root"

# 3) 重载
reload_tmux
reload_alacritty

echo "已切换主题: $name"
