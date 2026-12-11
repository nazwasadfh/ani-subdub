#!/bin/sh
# ani-subdub installer
#
#   curl -fsSL https://raw.githubusercontent.com/nazwasadfh/ani-subdub/main/install.sh | sh
#
# 1. requires ani-cli to be installed
# 2. updates ani-cli (sudo ani-cli -U)
# 3. installs ani-subdub to $BIN_DIR (default /usr/local/bin)
# 4. creates the `anime` shortcut next to it
#
# Options (after `sh -s --`):
#   --uninstall              remove ani-subdub and the shortcut
#   --skip-ani-cli-update    do not run `sudo ani-cli -U`
#
# SPDX-License-Identifier: GPL-3.0-or-later

set -u

repo="nazwasadfh/ani-subdub"
raw="${ANI_SUBDUB_RAW:-https://raw.githubusercontent.com/$repo/main}"
bin_dir="${BIN_DIR:-/usr/local/bin}"
link_name="anime"

die() {
    printf "\033[1;31mError: %s\033[0m\n" "$*" >&2
    exit 1
}
info() { printf "\033[1;34m==> %s\033[0m\n" "$*"; }
warn() { printf "\033[1;33mWarning: %s\033[0m\n" "$*" >&2; }

# always sudo (unless already root): used for `sudo ani-cli -U`
as_root() {
    if [ "$(id -u)" -eq 0 ]; then
        "$@"
    else
        command -v sudo >/dev/null || { printf "sudo is missing, cannot run: %s\n" "$*" >&2; return 1; }
        sudo "$@"
    fi
}

# run with sudo only when the target directory is not writable
as_owner() {
    _dir="$1" && shift
    if [ -w "$_dir" ]; then
        "$@"
    else
        command -v sudo >/dev/null || die "$_dir is not writable and sudo is missing"
        sudo "$@"
    fi
}

uninstall() {
    info "Removing ani-subdub from $bin_dir"
    [ -L "$bin_dir/$link_name" ] && [ "$(readlink "$bin_dir/$link_name")" = "ani-subdub" ] &&
        as_owner "$bin_dir" rm -f "$bin_dir/$link_name"
    as_owner "$bin_dir" rm -f "$bin_dir/ani-subdub"
    info "Done. ani-cli was left untouched."
    exit 0
}

update_ani_cli=1
for _arg in "$@"; do
    case "$_arg" in
        --uninstall) uninstall ;;
        --skip-ani-cli-update) update_ani_cli=0 ;;
        *) die "unknown option: $_arg" ;;
    esac
done

# 1. ani-cli must be there
ani_cli="${ANI_CLI_PATH:-$(command -v ani-cli || true)}"
[ -n "$ani_cli" ] && [ -f "$ani_cli" ] ||
    die "ani-cli is not installed. Install it first: https://github.com/pystardust/ani-cli#install"

command -v curl >/dev/null || die "curl is required"
for _dep in mpv fzf; do
    command -v "$_dep" >/dev/null || warn "$_dep not found; ani-subdub needs it to play (fzf can be replaced by rofi/dmenu)"
done

# 2. update ani-cli
if [ "$update_ani_cli" = 1 ]; then
    info "Updating ani-cli ($ani_cli)"
    command -v patch >/dev/null || warn "'patch' is missing, ani-cli -U will fail"
    as_root "$ani_cli" -U || warn "ani-cli update failed; continuing with the installed version"
else
    info "Skipping the ani-cli update"
fi

# 3. install ani-subdub
tmp="$(mktemp)" || die "mktemp failed"
trap 'rm -f "$tmp"' EXIT
trap 'exit 130' INT HUP TERM
info "Downloading ani-subdub from GitHub"
# cache-buster: raw.githubusercontent.com may serve a copy a few minutes old
curl -fsSL -H 'Cache-Control: no-cache' "$raw/ani-subdub?$(date +%s)" -o "$tmp" || die "could not download $raw/ani-subdub"
head -n 1 "$tmp" | grep -q '^#!/bin/sh' && grep -q '^version_number=' "$tmp" ||
    die "the downloaded file is not ani-subdub"
new_version="$(sed -nE 's/^version_number="([^"]+)"$/\1/p' "$tmp")"

if [ ! -d "$bin_dir" ]; then
    # sudo only if the nearest existing parent is not writable (else e.g. a
    # missing ~/.local would make ~/.local/bin owned by root)
    _parent="$(dirname "$bin_dir")"
    while [ ! -d "$_parent" ]; do _parent="$(dirname "$_parent")"; done
    as_owner "$_parent" mkdir -p "$bin_dir"
fi
info "Installing ani-subdub $new_version to $bin_dir/ani-subdub"
as_owner "$bin_dir" install -m 755 "$tmp" "$bin_dir/ani-subdub" || die "could not write $bin_dir/ani-subdub"

# 4. `anime` shortcut, without overwriting someone else's program
if [ -e "$bin_dir/$link_name" ] && ! { [ -L "$bin_dir/$link_name" ] && [ "$(readlink "$bin_dir/$link_name")" = "ani-subdub" ]; }; then
    warn "$bin_dir/$link_name already exists and is not ani-subdub; shortcut not created"
else
    as_owner "$bin_dir" ln -sf ani-subdub "$bin_dir/$link_name"
    _other="$(command -v "$link_name" 2>/dev/null || true)"
    [ -n "$_other" ] && [ "$_other" != "$bin_dir/$link_name" ] &&
        warn "'$link_name' resolves to $_other first in your PATH; use ani-subdub or fix PATH"
    info "Shortcut: $link_name -> ani-subdub"
fi

case ":$PATH:" in
    *":$bin_dir:"*) ;;
    *) warn "$bin_dir is not in your PATH" ;;
esac

# final compatibility check
ANI_CLI_PATH="$ani_cli" "$bin_dir/ani-subdub" --check || {
    warn "ani-subdub is installed, but it does not support this ani-cli version yet. Run 'ani-subdub -U' later."
    exit 0
}
info "Ready. Try: $link_name frieren"
