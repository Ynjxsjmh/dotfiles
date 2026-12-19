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

home_packages=(home config)
etc_packages=(etc)

if [ "${ID:-}" = "arch" ] || [[ " ${ID_LIKE:-} " == *" arch "* ]]; then
  home_packages+=(config-arch)
  etc_packages+=(etc-arch)
elif [ "${ID:-}" = "ubuntu" ] || [ "${ID:-}" = "debian" ] || [[ " ${ID_LIKE:-} " == *" ubuntu "* ]] || [[ " ${ID_LIKE:-} " == *" debian "* ]]; then
  home_packages+=(config-debian)
fi

stow --no-folding --restow -d "$repo_root" -t "$HOME" "${home_packages[@]}"
if [ "${ID:-}" = "ubuntu" ]; then
  "$repo_root/scripts/ubuntu-sources.sh"
fi
sudo env PATH="$PATH" stow --no-folding --restow -d "$repo_root" -t / "${etc_packages[@]}"
