#!/bin/sh
#
# Checks this machine can work in a requested scope and says plainly what is
# missing. Foreign-domain capabilities do not block a scoped change.
#
# Run before relying on an unverified host capability or after the environment
# changes. A clone with no git hooks commits without a secret scan, and a
# machine with flakes disabled fails every command in a way that looks like a
# broken flake rather than a missing setting.

# Guards this script's sed/grep/awk calls from Git for Windows' MSYS argument
# conversion (#79); see tool/version-control/hygiene. Inert elsewhere.
MSYS_NO_PATHCONV=1
MSYS2_ARG_CONV_EXCL='*'
export MSYS_NO_PATHCONV MSYS2_ARG_CONV_EXCL

cd "$(dirname "$0")/.." || exit 1

# Where the Unix-like flake is. Asked two questions below by path: whether
# this machine can resolve it at all, and which flavours it declares.
unixlike_flake=./unixlike

scope=${1:-all}
case "$scope" in
  all|unixlike|windows|common|repository) ;;
  *)
    echo "usage: tool/configs doctor [unixlike|windows|common|repository]" >&2
    exit 2
    ;;
esac

red='\033[31m'; yellow='\033[33m'; green='\033[32m'; dim='\033[2m'; off='\033[0m'
failed=0
candidate_unavailable=0

ok()   { printf "  ${green}✓${off} %s\n" "$1"; }
warn() { printf "  ${yellow}!${off} %s\n     ${dim}%s${off}\n" "$1" "$2"; }
bad()  { printf "  ${red}✗${off} %s\n     ${dim}%s${off}\n" "$1" "$2"; failed=1; candidate_unavailable=1; }

echo "Toolchain ($scope)"

if [ "$scope" = all ] || [ "$scope" = unixlike ]; then
  if command -v nix >/dev/null 2>&1; then
    ok "nix $(nix --version | awk '{print $NF}')"
  else
    bad "nix not on PATH" "Install it: https://docs.determinate.systems (recommended on WSL) or https://nixos.org/download/"
  fi

# `nix config show` needs nix-command itself to inspect nix-command, so it
# cannot tell you whether nix-command is enabled. Asking the flake in this
# repository to resolve its own metadata tests both flags at once, the way
# every other command here actually needs them.
#
# The error is kept rather than discarded. Every other way this probe can fail
# — no network, an untracked flake.nix, a read-only ~/.cache/nix — used to be
# reported as "flakes are not enabled", which sends you to export a variable
# that cannot help. Not knowing is its own answer, and it stays a ✗ because the
# question being asked is whether this machine can build.
  if command -v nix >/dev/null 2>&1; then
    if err=$(nix flake metadata --no-write-lock-file "$unixlike_flake" 2>&1 >/dev/null); then
      ok "nix-command and flakes enabled"
    else
      case "$err" in
        *"experimental Nix feature"*)
          bad "nix-command/flakes not enabled by default" \
              'export NIX_CONFIG="experimental-features = nix-command flakes" until the first home-manager switch writes it for you (see unixlike/modules/environments/shared/nix.nix)'
          ;;
        *)
          detail=$(printf '%s\n' "$err" \
                   | grep -v '^[[:space:]]*$' \
                   | tail -1 \
                   | sed 's/^[[:space:]]*//' \
                   | cut -c1-200)
          bad "could not ask the flake whether nix-command works" \
              "Not the experimental-features flag, so exporting NIX_CONFIG will not help. $detail"
          ;;
      esac
    fi
  fi

  command -v direnv >/dev/null 2>&1 && ok "direnv" \
    || warn "direnv not installed" "Optional. programs.direnv expects it once you switch; install via your OS package manager."
else
  ok "Unix-like toolchain is not required for the $scope scope"
fi

if [ "$scope" = windows ] || [ "$scope" = all ]; then
  # Only `pwsh.exe`, matching .githooks/pre-push. A Unix-like `pwsh` is present
  # in every home this repository configures, so accepting it here would report
  # a capability the hook does not agree exists.
  if command -v pwsh.exe >/dev/null 2>&1; then
    ok "native pwsh.exe available for Windows checks"
  else
    # Not a failure even when the scope is windows. Windows work is authored on
    # Linux and macOS clones, and the windows-latest CI job is its merge gate.
    warn "native PowerShell is unavailable" \
      "Windows checks stay unverified here; CI supplies that evidence."
    candidate_unavailable=1
  fi
fi

. ./tool/version-control/hooks.sh

echo
echo "Version control"
command -v python3 >/dev/null 2>&1 && python3 -c 'pass' >/dev/null 2>&1 \
  && ok "Python 3 executable for tracked workflow tools" \
  || bad "Python 3 unavailable" "Install Python 3 before running workflow or release tools."

if hooks_enabled; then
  ok "git hooks enabled"
else
  # A hard failure: without this a clone commits with no local policy or secret
  # scan. CI remains a backstop, not the primary feedback loop.
  bad "git hooks are NOT enabled" "Inspect with 'tool/configs setup', then enable with 'tool/configs setup --fix'."
fi

# INV repository/hook-evidence-recorded: silent when the log is absent, since
# a fresh clone or a --reset host has run no hook yet.
hook_log="$(git rev-parse --git-common-dir 2>/dev/null)/hooks-evidence.log"
if [ -s "$hook_log" ]; then
  ok "$(tool/version-control/hook-evidence | head -1)"
fi

git_name=$(git config --get user.name 2>/dev/null || true)
git_email=$(git config --get user.email 2>/dev/null || true)
if [ -n "$git_name" ] && [ -n "$git_email" ]; then
  ok "git identity configured ($git_name <$git_email>)"
else
  bad "git identity is incomplete" "Set user.name and user.email at the appropriate local or user scope before committing."
fi

if command -v gitleaks >/dev/null 2>&1; then
  if gitleaks git --help >/dev/null 2>&1; then
    ok "gitleaks git available for candidate verification"
  else
    warn "gitleaks lacks the git command" "Workflow candidate verification requires a gitleaks version with 'git'."
    candidate_unavailable=1
  fi
else
  warn "gitleaks not installed — commits will not be scanned for secrets" \
    "Local candidate verification requires it; CI scans only after you have pushed."
  candidate_unavailable=1
fi

if command -v gh >/dev/null 2>&1; then
  if gh auth status --hostname github.com >/dev/null 2>&1; then
    ok "gh authenticated for github.com"
  else
    warn "gh installed but not authenticated for github.com" "Run 'gh auth login' before reading issues or publishing work."
  fi
else
  warn "gh not installed — cannot read or file blocked issues" "Install: https://cli.github.com"
fi

if [ "$scope" = all ] || [ "$scope" = unixlike ]; then
  echo
  echo "Provider fixtures"
  ok "Unix-like flake outputs are synthetic test instances; real host flakes live in configs-hosts"
  ok "Run provider contract, payload and focused artifact checks here; host builds and activation belong to the consumer"

  echo
  echo "Karabiner (Darwin only)"
# Karabiner-Elements is a Homebrew cask that rewrites its own configuration
# file, so unixlike/modules/programs/desktop-tools/karabiner/tool compares that file rather than
# delivering it.
# These say whether this machine can run that comparison at all; they are
# warnings everywhere, because a clone that is not a Mac is not broken.
  if [ "$(uname -s)" = Darwin ]; then
    [ -d /Applications/Karabiner-Elements.app ] \
      && ok "Karabiner-Elements.app installed" \
      || warn "Karabiner-Elements.app is not installed" \
             "The cask is declared in unixlike/modules/programs/desktop-tools/karabiner/module.nix; 'just karabiner-check' reports drift until it is installed."
    # The cask installs it below the application's own support directory and
    # puts nothing on PATH, so the absolute path is the only probe that can
    # answer.
    karabiner_cli="/Library/Application Support/org.pqrs/Karabiner-Elements/bin/karabiner_cli"
    [ -x "$karabiner_cli" ] && ok "karabiner_cli installed" \
      || warn "karabiner_cli is not installed" \
             "Optional. The projection needs only the configuration file; karabiner_cli is the app's own CLI."
    [ -r "$HOME/.config/karabiner/karabiner.json" ] \
      && ok "host karabiner.json present" \
      || warn "no karabiner.json in this account" \
             "'just karabiner-check' reports that as drift, not as unverified. Start Karabiner-Elements once, or apply the desired state."
  else
    warn "Karabiner probes are Darwin-only" \
         "unixlike/modules/programs/desktop-tools/karabiner/tool reports unverified here; the Mac supplies that evidence."
  fi
fi

echo
if [ "$failed" -eq 1 ]; then
  printf "${red}Host inventory incomplete.${off} Fix the ✗ prerequisites before relying on those operations.\n"
fi
if [ "$candidate_unavailable" -eq 1 ]; then
  printf "${yellow}Local candidate verification unavailable.${off} See missing prerequisites above; source preparation can continue.\n"
else
  printf "${green}Local candidate prerequisites available.${off} Selected checks have not run.\n"
fi
if [ "$failed" -eq 1 ]; then
  exit 1
fi
printf 'Host inventory complete. This is capability evidence, not candidate or deployment verification.\n'
