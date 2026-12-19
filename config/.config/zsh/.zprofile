#!/bin/zsh

if [[ "${_SOURCED_PROFILE}" != 'yes' ]]; then
  emulate sh -c ". ${HOME}/.profile"
fi

export _SOURCED_ZSH_ZPROFILE='yes'


# Common functions are loaded from .zshenv for login and non-login shells.
