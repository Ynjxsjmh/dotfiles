#!/usr/bin/env bash
set -euo pipefail

root="${1:?theme root required}"
config_dir="${XDG_CONFIG_HOME:-$HOME/.config}/herdr"
config_file="$config_dir/config.toml"
base_file="$config_dir/dotfiles.config.toml"
fragment="$root/current/herdr.toml"

[[ -f "$base_file" ]] || exit 0

mkdir -p "$config_dir"
tmp=$(mktemp "$config_dir/.config.toml.XXXXXX")

cat "$base_file" > "$tmp"
if [[ -f "$fragment" ]]; then
  [[ ! -s "$tmp" ]] || printf '\n' >> "$tmp"
  cat "$fragment" >> "$tmp"
fi

if command -v herdr >/dev/null 2>&1 &&
   ! HERDR_CONFIG_PATH="$tmp" herdr config check >/dev/null; then
  rm -f "$tmp"
  exit 1
fi

chmod 600 "$tmp"
mv -f "$tmp" "$config_file"
if command -v herdr >/dev/null 2>&1; then
  herdr server reload-config >/dev/null 2>&1 || true
fi
