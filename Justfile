# Unix-like operations grouped by work and effects. Use just --list.
# INV unixlike/provider-entry-boundary
# Host-changing utilities still require an explicit request (AGENTS.md).
default:
    @just --list

# Inspect the broader clone/host capability inventory.
[group('environment')]
doctor:
    tool/doctor.sh

# Browse source declarations and an optional evaluated program inventory.
[group('source-navigation')]
[positional-arguments]
browse *args:
    @{{ quote(justfile_directory() + "/tool/configs") }} browse "$@"

# Run formatting, lint and the complete provider verification suite.
[group('provider-verification')]
check:
    unixlike/tool/checks/format
    unixlike/tool/checks/lint
    unixlike/tool/checks/test

# Check provider Nix formatting.
[group('provider-verification')]
format-check:
    unixlike/tool/checks/format

# Lint provider Nix source.
[group('provider-verification')]
lint:
    unixlike/tool/checks/lint

# Parse every declared Unix-like source payload with its own native tool.
[group('provider-verification')]
payloads:
    unixlike/tool/checks/payloads

# Compose every host in walk order and reversed; the toplevels must match.
[group('provider-verification')]
import-order:
    unixlike/tool/checks/import-order

# Run provider contract, payload, tooling and synthetic composition checks.
[group('provider-verification')]
test:
    unixlike/tool/checks/test

# List all home-manager generations
[group('host-observation')]
home-generations:
    home-manager generations

# Refresh provider inputs except explicitly documented exclusions
[group('provider-inputs')]
up:
    "{{justfile_directory()}}/unixlike/tool/refresh-inputs"

# Update one explicitly named provider input using Nix, e.g. just upp nixpkgs.
[group('provider-inputs')]
[positional-arguments]
upp input:
    #!/usr/bin/env bash
    set -euo pipefail
    case "$1" in
      ''|-*) echo 'upp requires one input name, not an option' >&2; exit 64 ;;
    esac
    nix flake update "$1" --flake {{ quote(justfile_directory() + "/unixlike") }}

# Format the nix code in this flake
[group('source-formatting')]
fmt:
    cd {{ quote(justfile_directory() + "/unixlike") }} && nix fmt .

# List nix-darwin generations on an already configured Mac.
[group('host-observation')]
darwin-generations:
    darwin-rebuild --list-generations

# Compare this Mac's Karabiner file and symbolic hotkeys with the public examples.
[group('host-observation')]
karabiner-check:
    unixlike/modules/programs/desktop-tools/karabiner/tool check

# Garbage collect unused nix store entries older than 7 days
[group('host-maintenance')]
gc:
    nix-collect-garbage --delete-older-than 7d

# Copy the rootfs archive somewhere `wsl --import` will actually read it
[group('host-transfer')]
nixos-stage dest="/mnt/c/WSL":
    #!/usr/bin/env bash
    set -euo pipefail
    [ -f nixos.wsl ] || { echo "Supply a reviewed consumer-built ./nixos.wsl archive first." >&2; exit 1; }
    [ -d "$(dirname "{{ dest }}")" ] || { echo "{{ dest }} is not reachable — is that drive mounted?" >&2; exit 1; }
    mkdir -p "{{ dest }}"
    cp nixos.wsl "{{ dest }}/nixos.wsl"
    gzip -t "{{ dest }}/nixos.wsl"
    win=$(printf '%s' "{{ dest }}/nixos.wsl" | sed 's|^/mnt/\([a-z]\)|\U\1:|; s|/|\\|g')
    echo
    echo "Staged and verified. From PowerShell or CMD — not from in here:"
    echo
    echo "  wsl --import NixOS C:\\WSL\\NixOS $win"
    echo
    echo "Then follow the consumer's reviewed installation procedure: the"
    echo "account is created locked, and ssh needs an authorized_keys copied in."
    echo
    echo "That registers a NEW distribution. Ubuntu is untouched;"
    echo "rollback is: wsl --unregister NixOS"

# Change the login shell, registering it if needed; refused on NixOS.
[group('host-maintenance')]
switch-shell:
    #!/usr/bin/env bash
    set -euo pipefail

    if [ -e /etc/NIXOS ]; then
      echo "The NixOS host configuration selects the login shell." >&2
      exit 1
    fi

    case "$(uname -s)" in
      # Registered in /etc/shells by the Darwin host configuration. The store path
      # behind it changes with every zsh update, this one does not.
      Darwin) TARGET_SHELL="/run/current-system/sw/bin/zsh" ;;
      # The standalone Home Manager profile.
      *)      TARGET_SHELL="$HOME/.nix-profile/bin/zsh" ;;
    esac

    if [ ! -x "$TARGET_SHELL" ]; then
      echo "$TARGET_SHELL does not exist yet; activate the home (or the Darwin system) first." >&2
      exit 1
    fi

    if [ "$SHELL" = "$TARGET_SHELL" ]; then
      echo "Current shell is already $TARGET_SHELL"
      exit 0
    fi

    if ! grep -Fxq "$TARGET_SHELL" /etc/shells; then
      echo "Registering $TARGET_SHELL in /etc/shells (needs sudo)"
      echo "$TARGET_SHELL" | sudo tee -a /etc/shells
    fi

    chsh -s "$TARGET_SHELL"
    echo "Login shell updated. Restart the WSL terminal for it to take effect."

# Write the local consumer checkout/host connection in Git metadata.
[group('consumer-development')]
dev-connect consumer host:
    @unixlike/tool/dev-host/main.py connect {{ quote(consumer) }} {{ quote(host) }}

# Disconnect local consumer development.
[group('consumer-development')]
dev-disconnect:
    @unixlike/tool/dev-host/main.py disconnect

# Read development state without initializing a session.
[group('consumer-development')]
dev-info:
    @unixlike/tool/dev-host/main.py info

# Write a local development recipe from the supplied file.
[group('consumer-development')]
dev-configure recipe:
    @unixlike/tool/dev-host/main.py configure {{ quote(recipe) }}

# Evaluate the connected consumer using the local provider.
[group('consumer-development')]
[positional-arguments]
dev-eval *args:
    @unixlike/tool/dev-host/main.py eval "$@"

# Build the connected consumer using the local provider.
[group('consumer-development')]
[positional-arguments]
dev-build *args:
    @unixlike/tool/dev-host/main.py build "$@"

# Explicit activation of the connected consumer using the local provider.
[group('consumer-development')]
dev-apply:
    @unixlike/tool/dev-host/main.py apply

# Verify the connected consumer using the local provider.
[group('consumer-development')]
[positional-arguments]
dev-verify *args:
    @unixlike/tool/dev-host/main.py verify "$@"

# Review with --plan; execute/resume the reviewed publication with --execute.
[group('consumer-development')]
[positional-arguments]
dev-promote *args:
    @unixlike/tool/dev-host/main.py promote "$@"
