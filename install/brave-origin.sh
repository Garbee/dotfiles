# shellcheck shell=bash
#
# Brave Origin: its extensions, and letting the 1Password extension talk to
# the 1Password app. Both apps are installed by install_brew_packages.
#
# Sourced by install-macos.sh; not meant to be run on its own.

BRAVE_ORIGIN_NMH_DIR="$HOME/Library/Application Support/BraveSoftware/Brave-Origin/NativeMessagingHosts"

# The 1Password extension reaches the app through a native messaging host,
# which the browser finds by its manifest in NativeMessagingHosts. 1Password
# writes that manifest for the browsers it knows about, and Brave Origin
# isn't one of them, so symlink brave-origin/com.1password.1password.json
# (a copy of the one 1Password writes for other Chromium browsers) there.
# A regular file with the same contents (say, copied there by hand) counts
# as already in place.
link_brave_origin_1password_host() {
  local name="com.1password.1password.json"
  local src="$DOTFILES/brave-origin/$name"
  local dest="$BRAVE_ORIGIN_NMH_DIR/$name"
  local label="1Password native messaging host for Brave Origin"
  local tilde='~' shown_dir
  shown_dir="${BRAVE_ORIGIN_NMH_DIR//"$HOME"/$tilde}"

  log "Brave Origin: 1Password native messaging host"

  if [[ -f "$dest" ]] && [[ ! -L "$dest" ]] && cmp -s "$src" "$dest"; then
    note "$shown_dir/$name is already a copy of $src"
    PRESENT+=("$label")
    return 0
  fi

  if [[ ! -e "$BRAVE_ORIGIN_NMH_DIR" ]] && [[ ! -L "$BRAVE_ORIGIN_NMH_DIR" ]]; then
    run mkdir -p "$BRAVE_ORIGIN_NMH_DIR"
  elif [[ ! -d "$BRAVE_ORIGIN_NMH_DIR" ]]; then
    note "$shown_dir is not a directory; leaving it alone."
    SKIPPED+=("$label (NativeMessagingHosts is not a directory)")
    return 0
  fi

  link_file "$label" "$src" "$dest" || true
}

BRAVE_ORIGIN_EXTERNAL_DIR="$HOME/Library/Application Support/BraveSoftware/Brave-Origin/External Extensions"

# Chrome Web Store extensions to install, one per line: the extension ID (from
# its Web Store URL or brave://extensions), then # and its name. The lines are
# read as data, not run.
BRAVE_ORIGIN_EXTENSIONS='
aeblfdkhhhdcdjpifhhbdiojplfjncoa # 1Password – Password Manager
cdglnehniifkbagbbombnjghhcihifij # Kagi Search
dhdgffkkebhmkfjojejmpbldmpobfkfo # Tampermonkey
neebplgakaahbhdphmkckjjcegoiijjo # Keepa - Amazon Price Tracker
'

# What each External Extensions file holds: install from the Web Store, and
# keep updating from there.
BRAVE_ORIGIN_EXTENSION_JSON='{
  "external_update_url": "https://clients2.google.com/service/update2/crx"
}'

# Install the extensions in BRAVE_ORIGIN_EXTENSIONS the way Chromium lets
# other programs do it: an <ID>.json file in External Extensions for each.
# The browser picks them up at its next start and downloads them from the
# Web Store. Each one starts disabled, behind a "New extension added" prompt
# that has to be accepted once: Chromium doesn't allow silent installs
# without a configuration profile. One that was removed in the browser stays
# removed. An extension that is already installed is left as it is.
install_brave_origin_extensions() {
  local line id name file tilde='~' shown_dir
  local pattern='^[[:space:]]*([a-p]{32})[[:space:]]*#[[:space:]]*(.*)$'
  shown_dir="${BRAVE_ORIGIN_EXTERNAL_DIR//"$HOME"/$tilde}"

  log "Brave Origin extensions"

  if [[ ! -e "$BRAVE_ORIGIN_EXTERNAL_DIR" ]] && [[ ! -L "$BRAVE_ORIGIN_EXTERNAL_DIR" ]]; then
    run mkdir -p "$BRAVE_ORIGIN_EXTERNAL_DIR"
  elif [[ ! -d "$BRAVE_ORIGIN_EXTERNAL_DIR" ]]; then
    note "$shown_dir is not a directory; leaving it alone."
    SKIPPED+=("Brave Origin extensions ($shown_dir is not a directory)")
    return 0
  fi

  while IFS= read -r line; do
    if [[ ! "$line" =~ $pattern ]]; then
      [[ "$line" =~ [^[:space:]] ]] &&
        note "install/brave-origin.sh: ignoring unrecognized line: $line"
      continue
    fi
    id="${BASH_REMATCH[1]}"
    name="${BASH_REMATCH[2]}"
    file="$BRAVE_ORIGIN_EXTERNAL_DIR/$id.json"

    if [[ -f "$file" ]] && [[ ! -L "$file" ]] &&
      [[ "$(cat "$file")" == "$BRAVE_ORIGIN_EXTENSION_JSON" ]]; then
      note "$name: already set up"
      PRESENT+=("Brave Origin extension: $name")
    elif [[ -e "$file" ]] || [[ -L "$file" ]]; then
      note "$name: $shown_dir/$id.json already exists with other contents; leaving it alone."
      SKIPPED+=("Brave Origin extension: $name ($id.json exists)")
    elif ((DRY_RUN)); then
      note "[dry-run] write $shown_dir/$id.json ($name)"
      DONE+=("[dry-run] Brave Origin extension: $name")
    elif printf '%s\n' "$BRAVE_ORIGIN_EXTENSION_JSON" >>"$file"; then
      note "$name: $shown_dir/$id.json written"
      DONE+=("Brave Origin extension: $name")
    else
      note "$name: could not write $shown_dir/$id.json"
      SKIPPED+=("Brave Origin extension: $name (write failed)")
    fi
  done <<<"$BRAVE_ORIGIN_EXTENSIONS"
}
