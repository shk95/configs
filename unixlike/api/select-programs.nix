{
  lib,
  catalog,
}: {
  programs ? {},
  groups ? {},
  extraChannels ? [],
}: let
  choices =
    (lib.evalModules {
      modules = [
        {
          options.programs =
            (import ./program-choices.nix {
              inherit lib;
              partial = true;
            }).programs
            catalog;
          config = {inherit programs;};
        }
      ];
    }).config.programs;
in
  import ./apply-programs.nix {inherit lib catalog;} {
    inherit groups extraChannels;
    programs = choices;
  }
