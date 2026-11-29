import ../../../../api/define-program.nix {
  id = "nodejs";
  group = "development";
  supply = {
    executables = ["node" "npm"];

    providers.nix = {
      identifier = "nodejs";
      packageOnly = true;
    };
  };
  channels.npm-global = let
    prefix = config: "${config.xdg.dataHome}/configs/npm-global";
  in {
    defaultVersion = "latest";
    commands = ["node" "npm"];
    validate = s: builtins.match "(@[a-z0-9][a-z0-9._-]*/)?[a-z0-9][a-z0-9._-]*" s.identifier != null;
    executable = {
      config,
      name,
      ...
    }: "${prefix config}/bin/${name}";
    home = {
      config,
      lib,
      ...
    }: {
      home.sessionVariablesExtra = (import ../../../../api/channels/cli-tools.nix {inherit lib;}).appendPath "${prefix config}/bin";
    };
    activate = {
      requests,
      tools,
      config,
      lib,
      ...
    }: let
      inherit (import ../../../../api/channels/cli-tools.nix {inherit lib;}) packages;
      install = {
        id,
        version,
      }: let
        manifest = "${prefix config}/lib/node_modules/${id}/package.json";
      in
        assert version == "latest" || builtins.match "(0|[1-9][0-9]*)([.](0|[1-9][0-9]*)){2}([-][0-9A-Za-z.-]+)?([+][0-9A-Za-z.-]+)?" version != null || throw "npm-global: expected an exact version for ${id}"; ''
          if ! ${lib.escapeShellArg tools.node} ${./npm-installed.cjs} ${lib.escapeShellArgs [manifest version "${prefix config}/bin"]}; then
            run env PATH=${lib.escapeShellArg (builtins.dirOf tools.node)}:"$PATH" \
              ${lib.escapeShellArg tools.npm} install --global --prefix ${lib.escapeShellArg (prefix config)} -- ${lib.escapeShellArg "${id}@${version}"} || exit 1
          fi
        '';
    in
      lib.concatMapStrings install (packages requests);
  };
}
