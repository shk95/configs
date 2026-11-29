import ../../../api/define-program.nix {
  id = "uv";
  group = "development";
  supply = {
    executables = ["uv"];

    nativeEnable = ["programs" "uv" "enable"];
    providers.nix.identifier = "uv";
  };
  modules.homeManager.shared = {
    config,
    lib,
    ...
  }: {programs.uv.enable = lib.mkDefault config.providerTools.programs.uv.nixSelected;};
  channels.uv-tool = let
    root = config: "${config.xdg.dataHome}/configs/uv-tool";
  in {
    defaultVersion = "latest";
    commands = ["uv"];
    validate = s: builtins.match "[A-Za-z0-9]([A-Za-z0-9._-]*[A-Za-z0-9])?" s.identifier != null;
    executable = {
      config,
      name,
      ...
    }: "${root config}/bin/${name}";
    home = {
      config,
      lib,
      ...
    }: {
      home.sessionVariablesExtra = (import ../../../api/channels/cli-tools.nix {inherit lib;}).appendPath "${root config}/bin";
    };
    activate = {
      requests,
      tools,
      config,
      lib,
      ...
    }: let
      # Python package indexes fold case and collapse runs of ".", "_" and "-".
      normalize = id: lib.concatStringsSep "-" (builtins.filter builtins.isString (builtins.split "[._-]+" (lib.toLower id)));
      inherit (import ../../../api/channels/cli-tools.nix {inherit lib normalize;}) packages;
      install = {
        id,
        version,
      }: let
        spec =
          if version == "latest"
          then id
          else "${id}==${version}";
      in
        assert version == "latest" || builtins.match "[0-9][a-zA-Z0-9.!+_-]*" version != null || throw "uv-tool: expected an exact version for ${id}"; ''
          run env ${lib.escapeShellArg "UV_TOOL_DIR=${root config}/tools"} ${lib.escapeShellArg "UV_TOOL_BIN_DIR=${root config}/bin"} \
            ${lib.escapeShellArg tools.uv} --no-config tool install -- ${lib.escapeShellArg spec} || exit 1
        '';
    in
      lib.concatMapStrings install (packages requests);
  };
}
