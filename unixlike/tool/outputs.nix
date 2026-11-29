{config, ...}: {
  perSystem = {pkgs, ...}: let
    readiness = pkgs.writeShellScriptBin "standalone-readiness" ''
      exec ${pkgs.python3}/bin/python3 ${./standalone-readiness} "$@"
    '';
  in {
    packages = {
      provider-contract = pkgs.writeText "program-contract.json" (builtins.toJSON config.flake.lib.contract);
    };
    apps = {
      standalone-readiness = {
        type = "app";
        program = "${readiness}/bin/standalone-readiness";
        meta.description = "Inspect prerequisites for a declared standalone Home";
      };
    };
  };
}
