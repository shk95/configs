# INV unixlike/tool-supply-ownership
{
  provider,
  configure,
}: let
  inherit (provider.inputs.nixpkgs) lib;
  system = "x86_64-linux";
  make = id: providers: {
    inherit id;
    group = "example";
    supply = {
      inherit providers;
    };
  };
  tool = {
    id = "runtime";
    group = "example";
    supply = {
      providers.nix = {
        identifier = "hello";
        packageOnly = true;
      };
    };
    modules.homeManager.shared = {config, ...}: {
      home.sessionVariables = lib.mkIf config.providerTools.programs.runtime.enable {DIRECT = "yes";};
    };
  };
  consumer = {
    platforms = [system];
    commands = ["hello"];
    activate = {tools, ...}: "run ${tools.hello} --version";
  };
  bootstrapper = {
    id = "bootstrapper";
    group = "example";
    supply = {
      executables = ["true"];
      providers.nix = {
        identifier = "coreutils";
        packageOnly = true;
      };
    };
    channels.bootstrap = {
      commands = ["true"];
      executable = {name, ...}: "/opt/example/bin/${name}";
      activate = _: "echo installing";
    };
  };
  catalog = (provider.lib.mkProgramCatalog [tool bootstrapper]).extend {
    programs = [
      (make "one" {consumer.identifier = "one";})
      (make "two" {consumer.identifier = "two";})
    ];
    extensions.runtime = {
      executables = ["hello"];
      providers.bootstrap.identifier = "runtime";
      channels = {
        inherit consumer;
        sibling = consumer;
      };
    };
  };
  choices = {
    one.enable = true;
    two.enable = true;
  };
  cfg = configure catalog choices [];
  selected = configure catalog (choices // {runtime.enable = true;}) [];
  mutable = configure catalog (choices // {runtime.provider = "bootstrap";}) [];
  shared = configure catalog choices ["sibling"];
  manager = builtins.head (builtins.filter (row: row.id == "runtime") shared.providerTools.inventory);
  duplicate = cfg.providerTools.channels.requests;
  cycle = catalog.extend {
    extensions.runtime.providers.recursive.identifier = "runtime";
    extensions.runtime.channels.recursive = consumer // {executable = {name, ...}: "/opt/loop/${name}";};
  };
  rejects = value: !(builtins.tryEval value).success;
  bad = definition: (catalog.extend {extensions.runtime.channels.broken = definition;});
  extra = c: channel: (configure c {} [channel]).home.activationPackage.drvPath;
in
  !cfg.providerTools.programs.runtime.enable
  && !(cfg.home.sessionVariables ? DIRECT)
  && selected.home.sessionVariables.DIRECT == "yes"
  && lib.hasSuffix "/bin/hello" cfg.providerTools.channels.tools.consumer.hello
  && duplicate.consumer != []
  && map (r: r.id) duplicate.nix == ["runtime"]
  && manager.selectionReason == "dependency"
  && manager.requiredBy == ["consumer" "sibling"]
  && map (r: r.id) shared.providerTools.channels.requests.nix == ["runtime"]
  && map (r: r.id) selected.providerTools.channels.requests.nix == ["runtime"]
  && mutable.providerTools.channels.tools.consumer.hello == "/opt/example/bin/hello"
  && builtins.elem "providerChannel-bootstrap" mutable.home.activation.providerChannel-consumer.after
  && mutable.home.activation.providerChannel-consumer.data == "run /opt/example/bin/hello --version"
  && (configure catalog {} ["consumer"]).providerTools.channels.active == ["consumer" "nix"]
  && (configure catalog {runtime.enable = true;} []).providerTools.channels.active == ["nix"]
  && rejects (configure catalog (choices // {runtime.enable = false;}) []).home.activationPackage.drvPath
  && rejects (configure cycle (choices // {runtime.provider = "recursive";}) []).home.activationPackage.drvPath
  && (configure (bad (consumer
    // {
      requires.extra = {
        program = "bootstrapper";
        executable = "true";
      };
    })) {} ["broken"]).providerTools.channels.tools.broken ? extra
  && rejects (bad (consumer
    // {
      requires.hello = {
        program = "bootstrapper";
        executable = "true";
      };
    }))
  && rejects (extra (bad (consumer
    // {
      requires.command = {
        program = "unknown";
        executable = "true";
      };
    })) "broken")
  && rejects (extra (bad (consumer
    // {
      requires.command = {
        program = "bootstrapper";
        executable = "typo";
      };
    })) "broken")
