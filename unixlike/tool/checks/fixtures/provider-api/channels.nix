# Exercise channel planning through an independent consumer's catalog.
{
  provider,
  program,
}: let
  inherit (provider.inputs.nixpkgs) lib;
  system = "x86_64-linux";
  base = provider.lib.mkProgramCatalog [program ../../../../modules/programs/package-managers/mise.nix];
  catalog = (base.extend {programs = [../../../../modules/programs/package-managers/flatpak.nix ../../../../modules/programs/package-managers/homebrew/module.nix];}).extend {
    extensions.mise.channels.local = provider.lib.defineChannel {
      commands = ["mise"];
      platforms = [system];
      home = {requests, ...}: {
        home.sessionVariables.CHANNEL_REQUESTS = lib.concatMapStringsSep "," (r: r.id) requests;
      };
    };
    extensions.external-hello.providers.local.identifier = "hello-local";
  };
  configure = collection: programs: extraChannels:
    (provider.inputs.home-manager.lib.homeManagerConfiguration {
      pkgs = provider.inputs.nixpkgs.legacyPackages.${system};
      modules = [
        collection.modules.homeManager.shared
        (collection.selectPrograms {inherit programs extraChannels;})
        {
          home = {
            username = "example";
            homeDirectory = "/home/" + "example";
            stateVersion = "25.11";
          };
        }
      ];
    }).config;
  # A third-party tool can itself supply the executable another channel needs.
  chained = catalog.extend {
    extensions.external-hello = {
      executables = ["hello"];
      providers.homebrew = {
        identifier = "hello";
        kind = "formula";
      };
      channels.reader = {
        platforms = [system];
        commands = ["hello"];
        activate = {tools, ...}: "run ${tools.hello} --version";
      };
    };
  };
  chain = configure chained {
    external-hello = {
      provider = "homebrew";
      preferences = ["greeting"];
    };
  } ["reader"];
  selected.external-hello.enable = true;
  basic = configure catalog selected [];
  explicit = configure catalog selected ["local" "local"];
  local = configure catalog {
    external-hello.enable = true;
    external-hello.provider = "local";
  } [];
  disabled = configure catalog {
    external-hello = {
      enable = false;
      provider = "local";
    };
  } [];
  preferred =
    program
    // {
      supply =
        program.supply
        // {
          platforms = [system];
          defaults.linux = "local";
          providers = {
            local.identifier = "hello";
            inherit (program.supply.providers) nix;
          };
        };
      id = "preferred";
    };
  ambiguous =
    preferred
    // {
      id = "ambiguous";
      supply = {
        providers = {
          local.identifier = "hello";
          mise.identifier = "hello";
        };
      };
    };
  multi = catalog.extend {programs = [preferred];};
  rejects = x: !(builtins.tryEval x).success;
in
  basic.providerTools.channels.active
  == ["nix"]
  && (import ./tool-dependencies.nix {inherit provider configure;})
  && !(chain.home.sessionVariables ? GREETING)
  && !chain.providerTools.programs.external-hello.enable
  && chain.providerTools.programs.external-hello.requested
  && chain.providerTools.editableTargets == []
  && chain.providerTools.channels.tools.reader.hello == "/home/linuxbrew/.linuxbrew/bin/hello"
  && builtins.elem "providerChannel-homebrew" chain.home.activation.providerChannel-reader.after
  && builtins.elem "providerHomebrew" chain.home.activation.providerChannel-homebrew.after
  && explicit.providerTools.channels.active == ["local" "nix"]
  && explicit.home.sessionVariables.CHANNEL_REQUESTS == ""
  && explicit.providerTools.programs.external-hello.provider == "nix"
  && local.home.sessionVariables.CHANNEL_REQUESTS == "external-hello"
  && disabled.providerTools.channels.active == ["nix"]
  && (configure multi {preferred.enable = true;} []).providerTools.programs.preferred.provider == "local"
  && (configure multi {
    preferred.enable = true;
    preferred.provider = "nix";
  } []).providerTools.channels.active
  == ["nix"]
  && rejects (catalog.extend {programs = [ambiguous];})
  && (catalog.extend {
    programs = [ambiguous];
    extensions.ambiguous.defaults.linux = "mise";
  }).programCatalog.ambiguous.defaultProviders.${
    system
  }
  == "mise"
  && rejects (configure base {} ["flatpak"]).home.activationPackage.drvPath
  && rejects (configure base {} ["homebrew"]).home.activationPackage.drvPath
  && !((configure catalog {} ["flatpak"]).home.activation ? providerChannel-flatpak)
  && (configure catalog {} ["flatpak"]).providerTools.channels.requests.nix != []
  && (configure catalog {flatpak.enable = true;} []).providerTools.channels.active == ["nix"]
  && (configure catalog {homebrew.enable = true;} []).providerTools.channels.active == ["nix"]
  && (configure catalog {homebrew.enable = true;} []).home.activation ? providerHomebrew
  && !((configure catalog {} []).home.activation ? providerHomebrew)
  && rejects (configure catalog {homebrew.enable = false;} ["homebrew"]).home.activationPackage.drvPath
  && !((configure catalog {} ["mise"]).home.activation ? providerChannel-mise)
  && (configure catalog {} ["mise"]).xdg.configFile ? "mise/conf.d/10-provider.toml"
  && (configure catalog {} ["homebrew"]).home.activation ? providerHomebrew
  && rejects (configure catalog {} ["unknown"]).home.activationPackage.drvPath
  && rejects (catalog.extend {extensions.mise.channels.nix.commands = ["mise"];})
  && rejects (catalog.extend {extensions.mise.channels.upstream.commands = ["mise"];})
  && rejects (catalog.extend {extensions.flatpak.channels.mise.commands = ["flatpak"];})
  && rejects (catalog.extend {extensions.mise.channels.typo.commands = ["missing"];})
  && catalog.contract.programSelection.channels.local.ownerProgram == "mise"
  && catalog.contract.programSelection.channels.mise.requires.mise
  == {
    program = "mise";
    executable = "mise";
  }
  && builtins.attrNames base.channels == ["mise" "nix"]
  && rejects (catalog.extend {extensions.external-hello.providers.unregistered.identifier = "hello";})
