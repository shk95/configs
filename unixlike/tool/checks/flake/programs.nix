# Exercise provider artifacts with the locked native executables.
# INV unixlike/generated-config-key-in-schema
{
  config,
  inputs,
  ...
}: {
  perSystem = {
    pkgs,
    system,
    ...
  }: let
    fixture = import ../fixtures/environments.nix {
      provider = {
        inherit inputs;
        inherit (config.flake) lib;
      };
    };
    sample = (fixture.home {environment.graphical = false;}).config.xdg.configFile."mise/conf.d/10-provider.toml".source.drvAttrs.value;
    fragment = (pkgs.formats.toml {}).generate "provider-tools.toml" sample;
    nativeHome =
      if pkgs.stdenv.hostPlatform.isDarwin
      then (fixture.mac {inherit system;}).config.home-manager.users.example
      else
        (fixture.home {
          inherit system;
          environment.graphical = false;
        }).config;
    commitizen = nativeHome.providerCommitizen.package;
  in {
    checks.programs-commitizen =
      pkgs.runCommand "checked-provider-commitizen" {
        nativeBuildInputs = [pkgs.gitMinimal commitizen];
      } ''
        export HOME="$TMPDIR/home"
        export XDG_CONFIG_HOME="$HOME/.config"
        export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
        mkdir -p "$HOME" "$TMPDIR/repo"
        cd "$TMPDIR/repo"
        git init -q
        git config user.name "Example"
        git config user.email "example@example.invalid"
        touch staged.txt
        git add staged.txt
        git cz --version | grep -F 'cz-cli ${commitizen.version}, cz-git '

        mkdir adapter
        cat > adapter/package.json <<'EOF'
        {"name":"fixture-adapter","version":"1.0.0","main":"index.js"}
        EOF
        cat > adapter/index.js <<'EOF'
        exports.prompter = (_, commit) => commit("test: exercise the Commitizen adapter");
        EOF
        printf '{"path":"./adapter"}\n' > .czrc
        git cz --dry-run > result
        grep -F 'cz-cli@${commitizen.version}, fixture-adapter@1.0.0' result
        grep -F 'staged.txt' result
        test -z "$(git rev-list --all)"
        cp result "$out"
      '';
    checks.programs-mise-config =
      pkgs.runCommand "checked-provider-mise-config" {
        nativeBuildInputs = [pkgs.mise pkgs.jq];
      } ''
        export HOME="$TMPDIR/home"
        export XDG_CONFIG_HOME="$HOME/.config"
        export XDG_DATA_HOME="$HOME/.local/share"
        export XDG_CACHE_HOME="$HOME/.cache"
        export MISE_OFFLINE=true
        mkdir -p "$XDG_CONFIG_HOME/mise/conf.d"
        ln -s ${fragment} "$XDG_CONFIG_HOME/mise/conf.d/10-provider.toml"
        printf '[tools]\njq = "latest"\n' > "$XDG_CONFIG_HOME/mise/config.toml"
        cp "$XDG_CONFIG_HOME/mise/config.toml" before.toml
        mise settings ls --json > settings.json
        jq -e '.aqua.baked_registry == false and .lockfile == false and .upgrade.auto_prune == false and .self_update.auto == false and .tool_update.global_auto == false' settings.json
        mise config ls --json > configs.json
        grep -q '10-provider.toml' configs.json
        grep -q 'config.toml' configs.json
        cmp before.toml "$XDG_CONFIG_HOME/mise/config.toml"
        # Also start the parser a second time against the read-only store fragment.
        mise settings ls --json >/dev/null
        # A matching installed version must satisfy latest during application,
        # without consulting releases or replacing it with a new version.
        mkdir -p "$XDG_DATA_HOME/mise/installs/node/22.0.0/bin"
        printf '#!/bin/sh\necho fixture-node\n' > "$XDG_DATA_HOME/mise/installs/node/22.0.0/bin/node"
        chmod +x "$XDG_DATA_HOME/mise/installs/node/22.0.0/bin/node"
        printf '[tools]\nnode = "latest"\n' > reuse.toml
        touch empty-system.toml
        MISE_GLOBAL_CONFIG_FILE="$PWD/reuse.toml" MISE_SYSTEM_CONFIG_FILE="$PWD/empty-system.toml" mise install
        test -f "$XDG_DATA_HOME/mise/installs/node/22.0.0/bin/node"
        printf '[settings]\nlockfile = [\n' > malformed.toml
        if MISE_GLOBAL_CONFIG_FILE="$PWD/malformed.toml" mise config ls --json >diagnostic 2>&1; then
          echo "mise accepted malformed TOML" >&2
          exit 1
        fi
        mkdir "$out"
        cp settings.json configs.json "$out/"
      '';
  };
}
