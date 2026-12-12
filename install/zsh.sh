# shellcheck shell=bash
#
# Zsh startup files. The login shell is bash; these cover tools that start
# zsh regardless (Antigravity).
#
# Sourced by install-macos.sh; not meant to be run on its own.

# Link ~/.zshenv and ~/.zprofile to the tracked ones.
link_zsh_files() {
  local name
  for name in zshenv zprofile; do
    log "Zsh: ~/.$name"
    link_file "Zsh ~/.$name" "$DOTFILES/zsh/$name" "$HOME/.$name" || true
  done
}
