#!/bin/bash
#
# Store the token for the shared sccache compiler cache in the login
# keychain, as the generic password "pnpr_token" for the current user.
# bash/profile.d/35-sccache.sh reads it from there in every new login shell
# and, when sccache is installed too, turns on cargo build caching.
#
# Not part of install-macos.sh: run it by hand on machines that should use
# the cache, then open a new terminal tab.
#
#   sccache/set-token.sh            store the token (asks for it, hidden)
#   sccache/set-token.sh --replace  replace a token that is already stored
#   sccache/set-token.sh --dry-run  say what would happen, change nothing
#
# An existing token is left alone unless --replace is given. The token is
# typed at security's own prompt, so it never appears in a command line, the
# shell history or a file.
#
# Runs under the system bash (3.2).

set -euo pipefail

SERVICE="pnpr_token"
ACCOUNT="${USER:-$(id -un)}"

DRY_RUN=0
REPLACE=0

usage() {
  printf 'Usage: %s [--replace] [--dry-run]\n' "${0##*/}"
}

main() {
  local arg
  for arg in "$@"; do
    case "$arg" in
      --dry-run) DRY_RUN=1 ;;
      --replace) REPLACE=1 ;;
      -h | --help)
        usage
        return 0
        ;;
      *)
        usage >&2
        return 2
        ;;
    esac
  done

  local exists=0
  if /usr/bin/security find-generic-password -a "$ACCOUNT" -s "$SERVICE" >/dev/null 2>&1; then
    exists=1
  fi

  if [[ "$exists" -eq 1 ]] && [[ "$REPLACE" -eq 0 ]]; then
    printf 'Already in place: keychain item "%s" for %s. Left alone; use --replace to change it.\n' \
      "$SERVICE" "$ACCOUNT"
    return 0
  fi

  local verb="store" update=""
  if [[ "$exists" -eq 1 ]]; then
    verb="replace"
    update="-U"
  fi

  if [[ "$DRY_RUN" -eq 1 ]]; then
    printf 'Would %s keychain item "%s" for %s.\n' "$verb" "$SERVICE" "$ACCOUNT"
    return 0
  fi

  if [[ ! -t 0 ]]; then
    printf 'This needs a terminal: security asks for the token.\n' >&2
    return 1
  fi

  printf 'Paste the token at the prompt (it is not shown), then once more to confirm.\n'
  # -w without a value, as the last option, makes security prompt for it.
  # shellcheck disable=SC2086  # $update is empty or -U
  /usr/bin/security add-generic-password $update \
    -a "$ACCOUNT" -s "$SERVICE" \
    -j "Token for the shared sccache compiler cache (dotfiles: sccache/set-token.sh)" \
    -w

  printf 'Done: %sd keychain item "%s" for %s.\n' "$verb" "$SERVICE" "$ACCOUNT"
  if ! command -v sccache >/dev/null 2>&1; then
    printf 'sccache is not installed, so caching stays off until it is (brew install sccache).\n'
  fi
  printf 'Open a new terminal tab to pick it up.\n'
}

main "$@"
