# One Ghostty configuration for graphical Unix-like hosts. The Home Manager
# module writes the same XDG config on Linux and macOS; package ownership is the
# platform-specific part.
import ../../../api/define-program.nix {
  id = "ghostty";
  group = "terminal-emulators";
  files.config = {
    target.xdg = "ghostty/config";
    mode = "editable";
  };
  supply = {
    requiredClasses = ["desktop"];
    nativeEnable = ["programs" "ghostty" "enable"];
    defaults = {
      linux = "nix";
      darwin = "homebrew";
    };
    providers = {
      nix = {
        identifier = "ghostty";
        platforms = ["x86_64-linux" "aarch64-linux"];
      };
      homebrew = {
        platforms = ["aarch64-darwin"];
        identifier = "ghostty";
        kind = "cask";
      };
    };
  };
  preferences.comfortablePadding.programs.ghostty.settings = {
    window-padding-x = 10;
    window-padding-y = 8;
  };
  modules.homeManager.desktop = {
    config,
    lib,
    pkgs,
    ...
  }: {
    programs.ghostty =
      lib.mkIf (
        (pkgs.stdenv.hostPlatform.isLinux && config.providerTools.programs.ghostty.nixSelected)
        || (
          config.providerTools.programs.ghostty.enable
          && config.providerTools.programs.ghostty.provider == "homebrew"
          && builtins.elem "ghostty" config.providerDarwin.homebrew.casks
          && config.providerDarwin.appSettings.enable
          && config.providerDarwin.appSettings.ghostty
        )
      ) {
        enable = lib.mkDefault true;

        # Manual integration survives switching shells inside Ghostty. The
        # feature list keeps Ghostty's precise xterm-ghostty capabilities locally,
        # installs terminfo on SSH destinations when possible, and falls back to
        # xterm-256color when the remote host cannot run tic.
        enableZshIntegration = lib.mkDefault true;
        enableFishIntegration = lib.mkDefault config.programs.fish.enable;
        settings = {
          shell-integration = lib.mkDefault "detect";
          shell-integration-features = lib.mkDefault "sudo,ssh-env,ssh-terminfo,path";
          window-padding-balance = lib.mkDefault true;
        };
      };
  };

  modules.homeManager.darwin = {
    config,
    lib,
    ...
  }: {
    options.providerDarwin.appSettings.ghostty = lib.mkOption {
      type = lib.types.bool;
      default = true;
    };
    config.programs.ghostty =
      lib.mkIf (
        config.providerTools.programs.ghostty.enable
        && config.providerTools.programs.ghostty.provider == "homebrew"
        && builtins.elem "ghostty" config.providerDarwin.homebrew.casks
        && config.providerDarwin.appSettings.enable
        && config.providerDarwin.appSettings.ghostty
      ) {
        # nixpkgs' Ghostty package is Linux-only. Homebrew owns the macOS app;
        # Home Manager still owns and writes its XDG configuration.
        package = null;
      };
  };
}
