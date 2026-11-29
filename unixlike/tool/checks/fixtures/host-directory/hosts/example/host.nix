{
  profiles = [../../linux.nix ../../example-tools.nix];
  systemModules = [
    ({pkgs, ...}: {
      services.flatpak.package = pkgs.flatpak.overrideAttrs (_: {pname = "fixture-flatpak";});
    })
  ];
  programExtensions.mise.channels.example = {
    commands = ["mise"];
    platforms = ["x86_64-linux"];
    home = {
      lib,
      requests,
      ...
    }: {
      home.sessionVariables.EXAMPLE_CHANNEL = lib.concatMapStringsSep "," (r: r.supply.identifier) requests;
    };
  };
  programExtensions.bat = {
    providers.example.identifier = "example-bat";
    files.note = {
      target.home = ".bat-note";
      source = ./host.nix;
    };
  };
  extraPrograms = [
    {
      id = "viewer";
      group = "examples";
      supply = {
        providers.flatpak.identifier = "org.example.Viewer";
      };
    }
  ];
  system = "x86_64-linux";
}
