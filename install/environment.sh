# shellcheck shell=bash
#
# Environment variables for the whole login session, including apps started
# from the Dock or Finder, which never read the shell startup files. A
# LaunchAgent, environment/local.environment.plist, runs
# environment/set-environment.sh at login to set them.
#
# The plist holds no machine-specific paths (it finds the script through
# $HOME/.dotfiles, where init.sh clones the repository), so it is tracked and
# symlinked. The script reads keys from the login keychain, and
# machine-specific values from ~/.environment.local (untracked) if it exists.
#
# Sourced by install-macos.sh; not meant to be run on its own.

ENV_AGENT_LABEL="local.environment"

install_environment_agent() {
  local label="Environment variables agent"
  local agents="$HOME/Library/LaunchAgents" plist domain name
  plist="$agents/$ENV_AGENT_LABEL.plist"
  domain="gui/$(id -u)"

  log "Environment variables for the login session"

  [[ -d "$agents" ]] || run mkdir -p "$agents"
  link_file "$label" "$DOTFILES/environment/$ENV_AGENT_LABEL.plist" "$plist" || return 0

  # Looks the items up without reading the keys themselves.
  for name in LANGFUSE_PUBLIC_KEY LANGFUSE_SECRET_KEY; do
    if ! security find-generic-password -s "$name" >/dev/null 2>&1; then
      note "$name is not in the login keychain, so no Langfuse variables will"
      note "be set. To store it (asks for the value), then set them without"
      note "logging out:"
      note "  security add-generic-password -a \"\$USER\" -s $name -w"
      note "  launchctl kickstart $domain/$ENV_AGENT_LABEL"
      SKIPPED+=("$name (not in the login keychain)")
    fi
  done

  # Load it now rather than at next login. Loading runs it (RunAtLoad); apps
  # that are already running keep the environment they started with.
  if launchctl print "$domain/$ENV_AGENT_LABEL" >/dev/null 2>&1; then
    note "Agent already loaded"
    PRESENT+=("$label loaded")
  elif run launchctl bootstrap "$domain" "$plist"; then
    DONE+=("$label loaded")
  else
    note "Could not load the agent; it will load at next login."
    SKIPPED+=("$label not loaded (launchctl bootstrap failed)")
  fi
}
