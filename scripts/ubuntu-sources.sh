#!/usr/bin/env bash
set -euo pipefail

output="${DOTFILES_UBUNTU_SOURCES_OUTPUT:-/etc/apt/sources.list}"
timestamp="${DOTFILES_BOOTSTRAP_TIMESTAMP:-$(date +%Y%m%d%H%M%S)}"
script_path="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)/$(basename "${BASH_SOURCE[0]}")"

if [ "$(id -u)" -ne 0 ] && [[ "$output" == /etc/* ]]; then
  if command -v sudo >/dev/null 2>&1; then
    exec sudo env \
      DOTFILES_BOOTSTRAP_TIMESTAMP="$timestamp" \
      DOTFILES_UBUNTU_SOURCES_OUTPUT="$output" \
      "$script_path"
  fi
  echo "sudo is required to write $output" >&2
  exit 1
fi

load_os_release() {
  # shellcheck disable=SC2034
  VERSION_CODENAME=""
  UBUNTU_CODENAME=""
  if [ -r /etc/os-release ]; then
    # shellcheck disable=SC1091
    . /etc/os-release
  fi
}

backup_path_for() {
  local file="$1"
  local candidate="${file}.bak.${timestamp}"
  local n=1

  while [ -e "$candidate" ] || [ -L "$candidate" ]; do
    candidate="${file}.bak.${timestamp}.${n}"
    n=$((n + 1))
  done

  printf '%s\n' "$candidate"
}

backup_existing() {
  local file="$1"
  local path

  path="$(backup_path_for "$file")"
  mv "$file" "$path"
  printf 'Backed up %s -> %s\n' "$file" "$path"
}

generate_sources() {
  local codename="$1"
  local archive_uri="$2"
  local security_uri="$3"

  cat <<EOF_SOURCES
# Managed by dotfiles/scripts/ubuntu-sources.sh.
# Ubuntu release: $codename
deb $archive_uri $codename main restricted universe multiverse
deb $archive_uri ${codename}-updates main restricted universe multiverse
deb $archive_uri ${codename}-backports main restricted universe multiverse
deb $security_uri ${codename}-security main restricted universe multiverse
EOF_SOURCES
}

main() {
  local codename archive_uri security_uri arch tmp

  load_os_release
  codename="${VERSION_CODENAME:-${UBUNTU_CODENAME:-}}"

  case "$codename" in
    bionic|focal|jammy)
      ;;
    *)
      echo "Unsupported Ubuntu release: ${codename:-unknown}" >&2
      exit 1
      ;;
  esac

  arch="$(dpkg --print-architecture 2>/dev/null || true)"
  case "$arch" in
    amd64|i386)
      archive_uri="http://archive.ubuntu.com/ubuntu"
      security_uri="http://security.ubuntu.com/ubuntu"
      ;;
    *)
      archive_uri="http://ports.ubuntu.com/ubuntu-ports"
      security_uri="http://ports.ubuntu.com/ubuntu-ports"
      ;;
  esac

  tmp="$(mktemp)"
  generate_sources "$codename" "$archive_uri" "$security_uri" > "$tmp"

  if [ -f "$output" ] && cmp -s "$tmp" "$output"; then
    printf '%s already matches the default Ubuntu source layout.\n' "$output"
    rm -f "$tmp"
    exit 0
  fi

  if [ -e "$output" ] || [ -L "$output" ]; then
    backup_existing "$output"
  else
    mkdir -p "$(dirname "$output")"
  fi

  install -m 0644 "$tmp" "$output"
  rm -f "$tmp"
  printf 'Wrote %s for Ubuntu %s.\n' "$output" "$codename"
}

main "$@"
