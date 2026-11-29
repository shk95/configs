# Darwin user service, package and Lua configuration have one owner.
import ../../../../api/define-program.nix {
  id = "paneru";
  group = "desktop-tools";
  files.config = {
    target = config:
      if config.xdg.enable
      then {xdg = "paneru/init.lua";}
      else {home = ".paneru.lua";};
    when = config: config.services.paneru.config != null;
    mode = "editable";
  };
  supply = {
    platforms = ["aarch64-darwin"];
    requiredClasses = ["darwin"];
    nativeEnable = ["services" "paneru" "enable"];
    kind = "service";
    providers.nix.identifier = "paneru";
  };
  modules = {inputs}: {
    homeManager.darwin = {
      config,
      lib,
      ...
    }: {
      imports = [inputs.paneru.homeModules.paneru];

      services.paneru = {
        enable = lib.mkDefault config.providerTools.programs.paneru.nixSelected;
        luaConfig.enable = true;
        config = lib.mkDefault ./init.lua;
      };
    };
  };
}
