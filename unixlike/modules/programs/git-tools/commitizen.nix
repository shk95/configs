import ../../../api/define-program.nix {
  id = "commitizen";
  group = "git-tools";
  supply = {
    nativeEnable = ["providerCommitizen" "enable"];
    providers.nix.identifier = "cz-cli";
  };
  modules.homeManager.shared = {
    config,
    lib,
    pkgs,
    ...
  }: let
    inherit (pkgs.cz-cli) version;
    adapterVersion = "1.14.0";
    adapterSource = pkgs.fetchurl {
      url = "https://registry.npmjs.org/cz-git/-/cz-git-${adapterVersion}.tgz";
      hash = "sha256-jT88eHYk1doaNLw1M9YxxlEWZcgHROJHyoQGAv+Saz8=";
    };
    adapter = pkgs.runCommand "cz-git-${adapterVersion}" {} ''
      mkdir -p "$out"
      tar -xzf ${adapterSource} --strip-components=1 -C "$out"
    '';
    # The Git source manifest carries a placeholder version. The CLI reads
    # the manifest under cliPath to print its banner before opening the prompt.
    cliMetadata = pkgs.writeTextDir "package.json" (builtins.toJSON {inherit version;});
    package = pkgs.writeTextFile {
      pname = "git-cz";
      inherit version;
      destination = "/bin/git-cz";
      executable = true;
      meta.mainProgram = "git-cz";
      text = ''
        #!${pkgs.nodejs}/bin/node
        const root = "${pkgs.cz-cli}/lib/node_modules/commitizen/dist/";
        const adapter = "${adapter}";
        if (process.argv.includes("--version")) {
          require(adapter);
          console.log("cz-cli ${version}, cz-git ${adapterVersion}");
          process.exit(0);
        }
        const config = require(root + "commitizen").configLoader.load() || { path: adapter };
        require(root + "cli/git-cz").bootstrap({ config, cliPath: "${cliMetadata}" });
      '';
    };
  in {
    options.providerCommitizen = {
      enable = lib.mkEnableOption "the wrapped Commitizen executable";
      package = lib.mkOption {
        type = lib.types.package;
        default = package;
        internal = true;
      };
    };
    config = {
      providerCommitizen.enable = lib.mkDefault config.providerTools.programs.commitizen.nixSelected;
      home.packages = lib.optional config.providerCommitizen.enable config.providerCommitizen.package;
    };
  };
}
