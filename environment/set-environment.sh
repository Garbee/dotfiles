#!/bin/bash
#
# Set environment variables for the whole login session, including apps
# started from the Dock or Finder, which never read the shell startup files.
# Run at login by the LaunchAgent next to it, local.environment.plist.
#
# Apps that are already running keep the environment they started with.
# To run this again without logging out, use `reloadenv`
# (bash/bashrc.d/45-functions.sh), which updates the current shell as well.
#
# This file is public: no keys here. They are read from the login keychain.
#
# Machine-specific values go in ~/.environment.local (untracked), a bash
# script sourced below, after the defaults it can override:
#
#   LANGFUSE_USER_ID="someone-else"
#
# It can also run `launchctl setenv NAME value` for variables of its own. If a
# command in it fails, this script stops there and sets no Langfuse variables,
# rather than falling back to the defaults.

set -euo pipefail

status=0

# Use Secretive's agent (keys in the Secure Enclave) for everything that talks
# to an SSH agent directly, such as git's SSH commit signing. ssh itself
# already uses it via IdentityAgent in ssh/config.
if [[ -d /Applications/Secretive.app ]]; then
  launchctl setenv SSH_AUTH_SOCK "$HOME/Library/Containers/com.maxgoedjen.Secretive.SecretAgent/Data/socket.ssh"
fi

# Defaults. Plain assignments, not ${NAME:-default}: when the agent is run
# again, this script can inherit the values it set last time.
LANGFUSE_BASE_URL="https://us.cloud.langfuse.com"
LANGFUSE_TRACING_ENVIRONMENT="local"
LANGFUSE_USER_ID="Jonathan Garbee"
TRACE_TO_LANGFUSE="true"

if [[ -r "$HOME/.environment.local" ]]; then
  # shellcheck source=/dev/null
  . "$HOME/.environment.local"
fi

# Langfuse tracing: all of it or none of it. It needs both keys, so if either
# is missing from the keychain (or empty), nothing is set and the script exits
# non-zero.
if public_key="$(security find-generic-password -s LANGFUSE_PUBLIC_KEY -w)" &&
  secret_key="$(security find-generic-password -s LANGFUSE_SECRET_KEY -w)" &&
  [[ -n "$public_key" && -n "$secret_key" ]]; then
  launchctl setenv LANGFUSE_PUBLIC_KEY "$public_key"
  launchctl setenv LANGFUSE_SECRET_KEY "$secret_key"
  launchctl setenv LANGFUSE_BASE_URL "$LANGFUSE_BASE_URL"
  launchctl setenv LANGFUSE_TRACING_ENVIRONMENT "$LANGFUSE_TRACING_ENVIRONMENT"
  launchctl setenv LANGFUSE_USER_ID "$LANGFUSE_USER_ID"
  launchctl setenv TRACE_TO_LANGFUSE "$TRACE_TO_LANGFUSE"
else
  echo "Langfuse: keys missing from the login keychain; nothing set." >&2
  status=1
fi

exit "$status"
