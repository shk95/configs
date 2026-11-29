import ../../../api/define-program.nix {
  id = "commitizen";
  group = "git-tools";
  supply.providers.nix = {
    identifier = "cz-cli";
    install.home = {pkgs, ...}: let
      adapterSource = pkgs.fetchurl {
        url = "https://registry.npmjs.org/cz-git/-/cz-git-1.14.0.tgz";
        hash = "sha256-jT88eHYk1doaNLw1M9YxxlEWZcgHROJHyoQGAv+Saz8=";
      };
      adapter = pkgs.runCommand "cz-git-1.14.0" {} ''
        mkdir -p "$out"
        tar -xzf ${adapterSource} --strip-components=1 -C "$out"
      '';
      commitizen = pkgs.writeScriptBin "git-cz" ''
        #!${pkgs.nodejs}/bin/node
        const root = "${pkgs.cz-cli}/lib/node_modules/commitizen/dist/";
        const adapter = "${adapter}";
        if (process.argv.includes("--version")) {
          require(adapter);
          console.log("cz-cli ${pkgs.cz-cli.version}, cz-git 1.14.0");
          process.exit(0);
        }
        const config = require(root + "commitizen").configLoader.load() || { path: adapter };
        require(root + "cli/git-cz").bootstrap({ config });
      '';
    in {
      home.packages = [commitizen];
    };
  };
}
