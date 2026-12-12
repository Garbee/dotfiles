# Cargo build caching with sccache: rustc runs through sccache, which looks
# in its local disk cache first, then in the shared, read-only WebDAV cache.
#
# Only when sccache is installed and the cache's token is in the login
# keychain; otherwise nothing is set and cargo builds as usual. Store the
# token with sccache/set-token.sh. This comes after 10-homebrew.sh and
# 20-path.sh, which put Homebrew's and ~/.cargo/bin's sccache on PATH.
#
# zsh/zprofile sources this file too, so it must stay valid zsh.
#
# Reading the keychain starts a program in every new tab, which these
# fragments otherwise avoid (bash/README.md, "Startup time"): it is the
# only way to keep the token out of a file.
if command -v sccache >/dev/null 2>&1 &&
  __sccache_token="$(/usr/bin/security find-generic-password \
    -a "${USER:-$(id -un)}" -s "pnpr_token" -w 2>/dev/null)" &&
  [[ -n "$__sccache_token" ]]; then
  export RUSTC_WRAPPER=sccache
  # Incremental builds can't be cached, so sccache skips them.
  export CARGO_INCREMENTAL=0
  export SCCACHE_MULTILEVEL_CHAIN=disk,webdav
  export SCCACHE_DIR="${SCCACHE_DIR:-$HOME/Library/Caches/Mozilla.sccache}"
  export SCCACHE_WEBDAV_ENDPOINT="https://registry.frithuz.dev/-/pnpr/v0/compiler-cache/frithuz"
  export SCCACHE_WEBDAV_TOKEN="$__sccache_token"
  export SCCACHE_WEBDAV_RW_MODE=READ_ONLY
fi
unset __sccache_token
