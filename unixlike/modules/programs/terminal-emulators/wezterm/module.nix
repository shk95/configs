# Unix-like WezTerm configuration. Windows owns an independent copy under
# windows/desired/files/wezterm.
import ../../../../api/define-program.nix {
  # A terminal emulator is a desktop application. WSL sessions use a
  # Windows-owned terminal and carry no Linux GUI applications.
  id = "wezterm";
  group = "terminal-emulators";
  files.config = {
    target.xdg = "wezterm/wezterm.lua";
    source = ./wezterm.lua;
    mode = "editable";
  };
  supply = {
    requiredClasses = ["desktop"];
    nativeEnable = ["programs" "wezterm" "enable"];
    providers.nix.identifier = "wezterm";
  };
  modules.homeManager.desktop = {
    config,
    lib,
    ...
  }: {
    programs.wezterm = {
      enable = lib.mkDefault config.providerTools.programs.wezterm.nixSelected;
      enableZshIntegration = lib.mkDefault true;
    };
  };
}
