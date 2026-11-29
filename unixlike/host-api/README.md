# Unix-like host composition API

Pass `hostDirectory` to `configs.lib.mkHostFlake`. Each immediate subdirectory
defines one final output, named for that directory.

```nix
{
  inputs.configs.url = "path:/path/to/configs/unixlike";
  outputs = inputs: inputs.configs.lib.mkHostFlake {
    inherit inputs;
    hostDirectory = ./hosts;
  };
}
```

The provider pins flake-parts and supplies the default systems and `perSystem`
package set. Pass host-owned flake modules in `imports`. Declare extra inputs
for host-owned dependencies such as installation tools. Where those tools
accept a nixpkgs input, set `inputs.<tool>.inputs.nixpkgs.follows = "configs/nixpkgs";`.

For a standalone Home Manager output, add these two files:

```nix
# hosts/example/host.nix
{config, ...}: {
  platform = "home";
  system = "x86_64-linux";
  user = "example";
  git = {name = "Example"; email = "example@example.invalid";};
  homeDirectory = "/home/${config.user}";
  profiles = ["git"];
}
```

```nix
# shared/profiles/git.nix
{programs.git = {enable = true; preferences = ["linearHistory"];};}
```

## Composing profiles

A name in `profiles` loads `shared/profiles/<name>.nix` from the consumer.
Set `profileDirectory` on `mkHostFlake` for another layout. Names and explicit
paths can be mixed. A profile can import other profiles with Nix `imports`.
A manifest may choose profiles conditionally from machine facts such as
`config.system` declared by the machine or its ordinary imports.

Select catalog programs, groups, preferences, files, supply channels and
environments in profiles. Native host modules can configure devices and install
native packages. A sibling `home.nix` is attached as a Home Manager module,
and `system.nix` as a NixOS or Darwin module. Standalone Home accepts only
home modules and requires an absolute `homeDirectory`. On integrated systems
the native system module defines the account and its home directory.

Profiles may declare typed options for per-machine values and attach reusable
native modules in `homeModules` and `systemModules`. The manifest receives
`hostName`, `inputs`, `lib` and `pkgs` for the host's system. The attached
native modules receive `host.name` and `host.user` through the directory loader.

A group selects its supported members in each host's extended catalog.
`programs.<id>.enable` overrides group selection. Leaving it unset lets one
profile supply preferences or files for a program selected in another. For
example, a profile can select the text tools and request Fzf's named preference:

```nix
{
  groups.text = true;
  programs.fzf.preferences = ["reverseBorder"];
}
```

Register additional program definitions with `extraPrograms`. Extend an existing
ID with `programExtensions.<id>` to offer a named preference, file or supplier.
The [program API](../api/README.md#program-owned-files-and-extensions) describes
the definition and extension fields.

## Discovering and explaining a host

Run the app in the consumer checkout:

```sh
nix run .#host-settings -- catalog example
nix run .#host-settings -- explain example git
nix run .#host-settings -- diff path:/path/to/before path:/path/to/after
```

`catalog HOST [ITEM]` lists the available choices, including the host's
extensions. `explain HOST PROGRAM` shows the effective selection, supplier,
preferences and contributing files. `diff` compares the evaluated policies of
two consumer flakes. Use `--flake REF` before `catalog` or `explain` to query
another checkout. If testing with a local override for the `configs` input,
set `CONFIGS_PROVIDER_OVERRIDE` to the same reference for the app's Nix queries.

For scripts, the consumer flake exposes `lib.hostDeclarations.<host>` (target and
machine facts), `lib.hostCatalogs.<host>` (choices), `lib.hostSettings.<host>`
(evaluated settings) and `lib.hostSelectionSources.<host>` (declaration files).

## Selecting programs across channels

The selected supplier activates its channel and requests the tools it needs.
A profile can override the default, for example
`programs.ruff = { enable = true; provider = "uv-tool"; version = "0.12.2"; };`.
Set `channels.extra = ["flatpak"];` to request a channel independently. See
[supply channels](../api/README.md#supply-channels) for the provider contract.

## Selecting an environment in a profile

Each target receives its base modules and identity with an empty profile list.
WSL and graphics default to off. Set `environment.graphical = true;` in a
desktop profile or `environment.wsl = true;` in a WSL profile. On NixOS,
selecting WSL attaches the pinned NixOS-WSL module and sets its default user.
The consumer owns UID, mount and access policy.

## Defining and selecting environment integrations

A key under `environment.integrations` selects the integration. Use `{}` for
its defaults. Profiles can contribute settings to the same integration.

```nix
{
  environment.graphical = true;
  environment.integrations = {
    niriSession.idle.lockAfter = 900;
    sshClient = {};
  };
}
```

Register a consumer-defined integration under `extraIntegrations`. For example,
a profile can declare its supported targets, typed settings and native modules:

```nix
{lib, ...}: {
  extraIntegrations.workspace = {
    targets = ["home" "nixos"];
    options.directory = lib.mkOption {type = lib.types.str;};
    modules = {settings, target}: {
      homeModules = [{home.sessionVariables.WORKSPACE = settings.directory;}];
    };
  };
  environment.integrations.workspace.directory = "$HOME/work";
}
```

`targets` lists supported output types (`home`, `nixos`, `darwin`). Set
`graphical = true` to require a graphical host. The module function receives
the effective settings and selected target and may return `homeModules` and
`systemModules`. Standalone Home accepts home modules only. Consumers using
the supply library directly can pass the same definitions to
`configs.lib.extend { integrations = { … }; }`.

## Building a host

Use the output for the machine's `platform`. For the example above:

```sh
nix eval --raw .#homeConfigurations.example.activationPackage.drvPath
nix build --no-link --print-out-paths .#homeConfigurations.example.activationPackage
```

| Platform | Build target in the consumer flake |
| --- | --- |
| `home` | `homeConfigurations.<host>.activationPackage` |
| `nixos` | `nixosConfigurations.<host>.config.system.build.toplevel` |
| `darwin` | `darwinConfigurations.<host>.config.system.build.toplevel` |

Builds require a builder or cached output for the target system. Activation is
a separate consumer operation. Before updating an existing installation, compare
the provider's [state versions](../modules/environments/state-versions.nix)
with the deployed generation and review persistent service data.

For programmatic composition, `configs.lib.hosts.mkNixos`, `mkDarwin` and
`mkHome` accept native module lists and profile paths. Supply `profileDirectory`
when passing profile names directly.

For standalone Home, run the provider's readiness probe on the target system:

```sh
nix eval --json .#lib.hostDeclarations.example > declaration.json
nix run 'path:/path/to/configs/unixlike#standalone-readiness' -- --declaration declaration.json
```
