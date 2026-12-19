#!/bin/zsh

typeset -U path PATH
path=("${HOME}/.local/bin" $path)

fpath=("${ZDOTDIR}/functions" $fpath)
autoload -Uz external-command-exists
autoload -Uz extract
autoload -Uz theme
autoload -Uz codex
autoload -Uz reboot
autoload -Uz space

emulate sh -c ". ${HOME}/.profile"

# Since the terminal emulator defaults to a non-login shell, we will rarely load
# .zprofile at login. Load it here as a backup.
if [[ "${_SOURCED_ZSH_ZPROFILE}" != 'yes' ]]; then
  source "${ZDOTDIR}/.zprofile"
fi

function is-os-linux() { [[ "${OS_TYPE}" == "Linux" ]]; }
function is-os-darwin() { [[ "${OS_TYPE}" == "Darwin" ]]; }
function is-os-macos() { [[ "${OS_TYPE}" == "Darwin" ]]; }
function is-os-freebsd() { [[ "${OS_TYPE}" == "FreeBSD" ]]; }

function is-distro-arch() { [[ "${DISTRO_TYPE}" == 'arch' ]]; }
function is-distro-debian() { [[ "${DISTRO_TYPE}" == 'debian' ]]; }
function is-distro-ubuntu() { [[ "${DISTRO_TYPE}" == 'ubuntu' ]]; }
function is-distro-debian-like() { is-distro-debian || is-distro-ubuntu; }
