#!/bin/sh
# ~/.profile is read by the display manager on login.

export _SOURCED_PROFILE='yes'
export DISABLE_ROS1_EOL_WARNINGS=1

# 让 codex / pi / cc-switch 把配置目录放在 ~/.config 下，保持 $HOME 干净。
export CODEX_HOME="$HOME/.config/codex"
export PI_CODING_AGENT_DIR="$HOME/.config/pi"
export CC_SWITCH_CONFIG_DIR="$HOME/.config/cc-switch"

export OS_TYPE
OS_TYPE="$(uname -s)"

export DISTRO_TYPE='unknown'
if [ -r /etc/os-release ]; then
  . /etc/os-release
  DISTRO_TYPE="${ID:-unknown}"
elif [ -r /etc/arch-release ]; then
  DISTRO_TYPE='arch'
elif [ -r /etc/debian_version ]; then
  DISTRO_TYPE='debian'
fi
