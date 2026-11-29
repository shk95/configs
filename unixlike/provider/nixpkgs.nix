# Standalone homes and integrated systems must evaluate packages with the same
# configuration. Named overlay keys give every consumer the same ordering.
# INV unixlike/import-order-independence
{
  lib,
  config,
  inputs,
  ...
}: let
  inherit (lib) attrValues mkOption types;
  inherit (lib.types) lazyAttrsOf functionTo attrs;
  # Bound here so the `config = …` below reads as nixpkgs' argument rather than
  # as something recursive.
  nixpkgsArgConfig = config.nixpkgsConfig;
in {
  options.nixpkgsConfig = mkOption {
    type = types.attrs;
    default = {};
    description = ''
      The `config` passed to nixpkgs, for every flavour. It is consumed twice and
      both are needed: `pkgs` below is what the standalone flavour evaluates
      against, and `nixpkgs.config` in `provider.nix` is what the
      NixOS flavour uses — `useGlobalPkgs` makes home-manager take the system's
      pkgs and refuses its own `nixpkgs.*` options outright.
    '';
  };

  options.nixpkgsOverlays = mkOption {
    type = lazyAttrsOf (functionTo (functionTo attrs));
    default = {};
    description = ''
      The overlays passed to nixpkgs, for every flavour, keyed by name so
      `attrValues` reads them back in a deterministic order. It is consumed
      twice and both are needed, the same way `nixpkgsConfig` is: `pkgs`
      below is what the standalone flavour evaluates against, and
      `nixpkgs.overlays` in `provider.nix` is what the NixOS and
      darwin flavours use under `useGlobalPkgs`. A flavour-specific overlay
      still lands here, not in a class module, and restricts itself with
      `lib.optionalAttrs prev.stdenv.hostPlatform.isDarwin` or the like.
    '';
  };

  config = {
    nixpkgsConfig.allowUnfree = true;

    # flake-parts defaults `pkgs` to `inputs.nixpkgs.legacyPackages`, which
    # carries no config at all. It sets that with `mkOptionDefault`, so replacing
    # it here needs no `mkForce`.
    perSystem = {system, ...}: {
      _module.args.pkgs = import inputs.nixpkgs {
        inherit system;
        config = nixpkgsArgConfig;
        overlays = attrValues config.nixpkgsOverlays;
      };
    };
  };
}
