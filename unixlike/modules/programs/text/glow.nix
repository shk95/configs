import ../../../api/define-program.nix {
  id = "glow";
  group = "text";
  preferences.lightStyle.providerGlow.style = "light";
  supply = {
    nativeEnable = ["providerGlow" "enable"];
    providers.nix.identifier = "glow";
  };
  modules.homeManager.shared = {
    config,
    lib,
    pkgs,
    ...
  }: let
    style = config.providerGlow.style;
    settings = (pkgs.formats.yaml {}).generate "glow.yml" {inherit style;};
    # Glow 3.0.0's TUI reads GLAMOUR_STYLE ahead of its YAML/CLI style.
    # Clear it only in this process so its own configuration controls both views.
    glow = pkgs.symlinkJoin {
      inherit (pkgs.glow) pname version;
      meta.mainProgram = "glow";
      paths = [pkgs.glow];
      nativeBuildInputs = [pkgs.makeWrapper];
      postBuild = ''
        wrapProgram "$out/bin/glow" --unset GLAMOUR_STYLE
      '';
    };
  in {
    options.providerGlow = {
      enable = lib.mkEnableOption "the wrapped Glow executable";
      package = lib.mkOption {
        type = lib.types.package;
        default = glow;
        internal = true;
      };
      style = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        internal = true;
      };
    };
    config = {
      providerGlow.enable = lib.mkDefault config.providerTools.programs.glow.nixSelected;
      home.packages = lib.optional config.providerGlow.enable config.providerGlow.package;
      xdg.configFile."glow/glow.yml" = lib.mkIf (style != null) {source = lib.mkDefault settings;};
      home.file."Library/Preferences/glow/glow.yml" = lib.mkIf (style != null && pkgs.stdenv.hostPlatform.isDarwin) {source = lib.mkDefault settings;};
    };
  };
}
