#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"

if [ "$(id -u)" -eq 0 ]; then
  echo "Run ./bootstrap.sh as your normal user." >&2
  exit 1
fi

stow --no-folding --restow -d "$repo_root" -t "$HOME" home config

if [ -r /etc/os-release ]; then
  # shellcheck disable=SC1091
  . /etc/os-release
fi

if [ "${ID:-}" = "ubuntu" ]; then
  "$repo_root/scripts/ubuntu-sources.sh"
fi

if [ "${ID:-}" = "arch" ] || [[ " ${ID_LIKE:-} " == *" arch "* ]]; then
  # Arch-specific /etc files live under etc-arch.
  sudo env PATH="$PATH" stow --no-folding --restow -d "$repo_root" -t / etc etc-arch
else
  sudo env PATH="$PATH" stow --no-folding --restow -d "$repo_root" -t / etc
fi
