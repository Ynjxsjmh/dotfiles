#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"

if [ "$(id -u)" -eq 0 ]; then
  echo "Run ./bootstrap.sh as your normal user." >&2
  exit 1
fi

if [ -r /etc/os-release ]; then
  # shellcheck disable=SC1091
  . /etc/os-release
fi

home_packages=(home config theme)
etc_packages=(etc)

if [ "${ID:-}" = "arch" ] || [[ " ${ID_LIKE:-} " == *" arch "* ]]; then
  home_packages+=(config-arch)
  etc_packages+=(etc-arch)
elif [ "${ID:-}" = "ubuntu" ] || [ "${ID:-}" = "debian" ] || [[ " ${ID_LIKE:-} " == *" ubuntu "* ]] || [[ " ${ID_LIKE:-} " == *" debian "* ]]; then
  home_packages+=(config-debian)
fi

# Prepare an existing target for stow:
# - keep symlinks that already point at the intended source
# - delete matching plain files so stow can take ownership cleanly
# - move different plain files aside with a timestamped backup
backup_conflicting_file() {
  local source="$1"
  local target="$2"

  if [[ -L "$target" ]]; then
    local resolved_target
    resolved_target="$(readlink -f -- "$target" 2>/dev/null || true)"
    [[ -n "$resolved_target" && "$resolved_target" == "$source" ]] && return 0
  elif [[ ! -f "$target" ]]; then
    return 0
  elif cmp -s -- "$source" "$target"; then
    rm -- "$target"
    return 0
  fi

  local backup="${target}.bak.$(date +%Y%m%d-%H%M%S)"
  mv -- "$target" "$backup"
  printf 'Backed up %s to %s\n' "$target" "$backup" >&2
}

# Avoid --restow here: GNU Stow 2.3.1 can trip over unrelated symlink trees
# under $HOME, so we back up local file conflicts and do a plain stow pass.
backup_conflicting_file "$repo_root/home/.profile" "$HOME/.profile"
backup_conflicting_file "$repo_root/home/.zshenv" "$HOME/.zshenv"
backup_conflicting_file "$repo_root/home/.labelmerc" "$HOME/.labelmerc"
backup_conflicting_file "$repo_root/config/.config/pi/keybindings.json" "$HOME/.config/pi/keybindings.json"
backup_conflicting_file "$repo_root/config/.config/mpv/mpv.conf" "$HOME/.config/mpv/mpv.conf"
backup_conflicting_file "$repo_root/config/.config/mpv/input.conf" "$HOME/.config/mpv/input.conf"

if [ "${ID:-}" = "arch" ] || [[ " ${ID_LIKE:-} " == *" arch "* ]]; then
  backup_conflicting_file "$repo_root/config-arch/.config/zsh/distro-arch.zsh" "$HOME/.config/zsh/distro-arch.zsh"
elif [ "${ID:-}" = "ubuntu" ] || [ "${ID:-}" = "debian" ] || [[ " ${ID_LIKE:-} " == *" ubuntu "* ]] || [[ " ${ID_LIKE:-} " == *" debian "* ]]; then
  backup_conflicting_file "$repo_root/config-debian/.config/zsh/distro-debian.zsh" "$HOME/.config/zsh/distro-debian.zsh"
fi

stow --no-folding --stow -d "$repo_root" -t "$HOME" "${home_packages[@]}"

# 初始化配色主题指针（已存在则不覆盖用户当前选择）。
if [ -x "$HOME/.config/theme/apply.sh" ] && [ ! -e "$HOME/.config/theme/current" ]; then
  "$HOME/.config/theme/apply.sh" default || true
fi

if [ "${ID:-}" = "ubuntu" ]; then
  "$repo_root/scripts/ubuntu-sources.sh"
fi
sudo env PATH="$PATH" stow --no-folding --stow -d "$repo_root" -t / "${etc_packages[@]}"
