# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
# Initialization code that may require console input (password prompts, [y/n]
# confirmations, etc.) must go above this block; everything else may go below.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# History
HISTFILE=${ZDOTDIR:-${HOME}}/.histfile
# The maximum number of events stored in the internal history list.
HISTSIZE=10000
# The maximum number of history events to save in the history file.
SAVEHIST=50000
bindkey -v
# End of lines configured by zsh-newuser-install
# The following lines were added by compinstall
zstyle :compinstall filename '${ZDOTDIR}/.zshrc'

autoload -Uz compinit
compinit
# End of lines added by compinstall


# Load Antigen
source ~/.antigen/antigen.zsh

# Load Antigen configurations
antigen init ${ZDOTDIR}/.antigenrc
source "${ZDOTDIR}/plugins/plugins-config"

# `antigen use oh-my-zsh` pulls in oh-my-zsh's lib/history.zsh, which runs
# `setopt share_history`: every command is appended to $HISTFILE immediately and
# the file is re-read before each history lookup, so the up-arrow in one terminal
# also walks through commands typed in other terminals. Turn the sharing off but
# keep the immediate appending, otherwise zsh falls back to writing its whole
# in-memory list at exit and clobbers the commands recorded by other shells.
unsetopt share_history
setopt inc_append_history

# oh-my-zsh's history.zsh raises HISTSIZE to 50000 and only touches these when
# they are unset/smaller, so restate our own values *after* it has been loaded.
HISTSIZE=10000
SAVEHIST=50000

# To customize prompt, run `p10k configure` or edit ~/.p10k.zsh.
[[ ! -f ${ZDOTDIR}/.p10k.zsh ]] || source ${ZDOTDIR}/.p10k.zsh

source "${ZDOTDIR}/aliases.zsh"
# Load whichever distro-specific fragment has been stowed.
for distro_zsh in "${ZDOTDIR}/distro-debian.zsh" "${ZDOTDIR}/distro-arch.zsh"; do
  [[ -r "$distro_zsh" ]] && source "$distro_zsh"
done

if external-command-exists zoxide; then
  eval "$(zoxide init zsh)"
fi

