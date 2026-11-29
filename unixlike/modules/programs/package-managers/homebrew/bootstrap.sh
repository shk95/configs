#!/usr/bin/env bash
# Bootstrap the upstream Homebrew distribution, independently of Nix.
set -euo pipefail

die() { printf 'Homebrew: %s\n' "$*" >&2; exit 1; }

as_owner() {
  if [[ $platform == Darwin ]]; then
    /usr/bin/sudo -H -u "$owner" -- "$@"
  else
    "$@"
  fi
}

ready() {
  [[ -x "$prefix/bin/brew" ]] || return 1
  local repository
  repository=$(as_owner "$prefix/bin/brew" --repository) || return 1
  [[ -d $repository ]] || return 1
  as_owner test -w "$repository" || die "the Homebrew repository at $repository must be writable by its installation owner"
  [[ $(as_owner "$prefix/bin/brew" --prefix) == "$prefix" ]] &&
    as_owner "$prefix/bin/brew" --version >/dev/null
}

download() {
  curl --fail --silent --show-error --location --retry 2 --proto '=https' --proto-redir '=https' \
    --output "$1" "$2"
  local actual
  if [[ $platform == Darwin ]]; then
    actual=$(shasum -a 256 "$1")
  else
    actual=$(sha256sum "$1")
  fi
  [[ ${actual%% *} == "$3" ]] || die "checksum mismatch for $2"
}

install_mac() {
  local package="$work/Homebrew.pkg"
  download "$package" https://github.com/Homebrew/brew/releases/download/7.0.17/Homebrew.pkg \
    8249171f85342846c88164a244270fb2d6ff71aa2b059918cc2b9a5209c20a11

  # The official pkg reads this root-owned file to choose its non-root owner,
  # including when no one is logged in. Preserve existing MDM configuration.
  local selection=/private/var/tmp/.homebrew_pkg_user.plist
  if [[ ! -e "$selection" && ! -L "$selection" ]]; then
    local temporary="$work/user.plist"
    /usr/bin/plutil -create xml1 "$temporary"
    /usr/bin/plutil -insert HOMEBREW_PKG_USER -string "$owner" "$temporary"
    /usr/sbin/chown root:wheel "$temporary"
    /bin/chmod -N "$temporary"
    /bin/chmod 600 "$temporary"
    /bin/link "$temporary" "$selection"
    owned_selection="$selection"
    /bin/rm "$temporary"
  fi
  # Homebrew ignores an override with any ACL entry (one extra line from ls -le).
  # shellcheck disable=SC2012
  [[ ! -L "$selection" && $(stat -f '%HT %u %Lp %l' "$selection") == 'Regular File 0 600 1' &&
    $(ls -led "$selection" | wc -l) -eq 1 &&
    $(/usr/bin/plutil -extract HOMEBREW_PKG_USER raw -expect string -o - -- "$selection") == "$owner" ]] ||
    die "the installer user override at $selection must select $owner"
  /usr/sbin/installer -pkg "$package" -target /
}

install_linux() {
  local installer="$work/install.sh"
  download "$installer" https://raw.githubusercontent.com/Homebrew/install/e09ddecb4d4f4a3e776c00c62e010276133d1eed/install.sh \
    34090c61925f5d5c4caca7f1f7089efac33056b1603b4d62b4671d8d22f28fb3
  NONINTERACTIVE=1 bash "$installer"
}

cleanup() {
  if [[ -n $owned_selection ]]; then rm -f -- "$owned_selection"; fi
  rm -rf -- "$work"
}

bootstrap() {
  if ready; then return; fi
  local parent
  if [[ $platform == Darwin ]]; then parent=/private/var/tmp; else parent=${TMPDIR:-/tmp}; fi
  work=$(mktemp -d "$parent/homebrew-install.XXXXXXXX")
  owned_selection=''
  trap cleanup EXIT
  trap 'exit 1' HUP INT TERM
  if [[ $platform == Darwin ]]; then install_mac; else install_linux; fi
  ready || die "installer finished without a working $prefix/bin/brew"
}

main() {
  platform=$(uname -s)
  case "$platform" in
    Darwin)
      export PATH=/usr/bin:/bin:/usr/sbin:/sbin
      prefix=/opt/homebrew
      owner=${1:?expected the Homebrew installation owner}
      local uid
      uid=$(id -u "$owner") || die "unknown account $owner"
      [[ $EUID == 0 && $uid != 0 ]] || die 'run as root for an existing non-root account'
      if [[ ${2:-} != --locked ]]; then
        exec /usr/bin/lockf -k /var/run/configs-homebrew.lock /bin/bash "$0" "$owner" --locked
      fi
      ;;
    Linux)
      prefix=/home/linuxbrew/.linuxbrew
      [[ $EUID != 0 ]] || die 'run as the Homebrew installation owner'
      local state="${XDG_STATE_HOME:-$HOME/.local/state}/homebrew"
      mkdir -p "$state"
      exec 9>>"$state/bootstrap.lock"
      flock -x 9
      ;;
    *) die "unsupported platform $platform" ;;
  esac
  bootstrap
}

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then main "$@"; fi
