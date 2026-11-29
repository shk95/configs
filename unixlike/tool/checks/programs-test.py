#!/usr/bin/env python3
"""Selection, complete inventory, supplier and lifecycle regression probes."""
# INV unixlike/tool-supply-ownership
# INV unixlike/editable-file-generation-backup
import json
from pathlib import Path
import subprocess
import tempfile
import os
import shutil

root = Path(__file__).resolve().parents[2]
prefix = '''let
  p = builtins.getFlake "path:ROOT";
  profileSource = /. + "ROOT/tool/checks/fixtures/provider-api/isolated-program.nix";
  fixture = import (p.outPath + "/tool/checks/fixtures/environments.nix") {provider=p;};
  lib = p.inputs.nixpkgs.lib;
  spec = {system = "x86_64-linux"; user = "example"; homeDirectory = "/home/" + "example";
    git = {name = "Example"; email = "example@example.invalid";}; environment.graphical = false;};
  home = modules: (fixture.home (spec // {homeModules = modules;}));
  cfg = modules: (home modules).config;
  miseTools = c: builtins.listToAttrs (map (r: {name=r.supply.identifier; value=r.version;}) c.providerTools.channels.requests.mise);
  row = id: c: builtins.head (builtins.filter (r: r.id == id) c.providerTools.inventory);
  mac = modules: fixture.mac {system = "aarch64-darwin"; user = "example"; inherit (spec) git;
    homeModules = modules; systemModules = [({pkgs,...}: {system.primaryUser = "example"; users.users.example.home = "/Users/" + "example";
      homebrew.enable = true; homebrew.brews = ["mas"]; homebrew.masApps.Example = 123; environment.systemPackages = [pkgs.hello];})];};
in '''.replace('ROOT', str(root))

def evaluate(expr):
    return subprocess.run(['nix', 'eval', '--impure', '--json', '--expr', prefix + expr], text=True, capture_output=True)

positive = '''let
  c = cfg [];
  off = cfg [{providerTools.programs = {codex.enable = false; ripgrep.enable = false; bat.enable = false;};}];
  native = cfg [{programs.bat.enable = false;}];
  nativeBat = cfg [{providerTools.groups.text = false; programs.bat.enable = true;}];
  versioned = cfg [{providerTools.programs.codex.version = "0.100";}];

  withoutAgents = {providerTools.groups.agents = false;};
  allOff = cfg [withoutAgents];
  packageManagers = cfg [withoutAgents {providerTools.groups.package-managers = true;}];
  extra = cfg [({pkgs,...}: {home.packages = [pkgs.hello];})];
  m = (mac []).config;
  macWith = module: ((mac []).extendModules {modules = [module];}).config;
  forcedCasks = macWith {homebrew.casks = lib.mkForce ["obsidian"];};
  disabledBrew = macWith {homebrew.enable = lib.mkForce false;};
  skipBrewSettings = c: let h = c.home-manager.users.example;
  in !h.programs.ghostty.enable && !(h.home.activation ? karabinerDesiredState)
    && !(row "ghostty" c).selected && !(row "karabiner-elements" c).selected
    && !(row "ghostty" h).selected && !(row "karabiner-elements" h).selected;
  directBrew = ((mac [{providerTools.groups.files = false;}]).extendModules {
    modules = [{homebrew.brews = ["fd"];}];
  }).config;
  settingsOff = (mac [{providerDarwin.appSettings.enable = false;}]).config;
  appOff = (mac [{providerTools.programs.ghostty.enable = false;}]).config;
  graphical = modules: (fixture.home (spec // {environment.graphical = true; homeModules = modules;})).config;
  desktopOff = {providerTools.programs = {zellij.enable = false; ghostty.enable = false; wezterm.enable = false;};};
  linuxDesktop = graphical [];
  ghosttyConfigOnly = graphical [{programs.ghostty = {package = null; systemd.enable = false;};}];
  noEmulators = graphical [{providerTools.groups.terminal-emulators = false;}];
  multiplexersOff = {providerTools.groups.terminal-multiplexers = false;};
  noMultiplexers = graphical [multiplexersOff];
  restoredZellij = graphical [multiplexersOff {providerTools.programs.zellij.enable = true;}];
  forcedGroups = {
    providerTools.groups = {text = false; terminal-multiplexers = true; terminal-emulators = true;};
  };
  forcedHome = home [forcedGroups];
  gitToolsOff = {providerTools.groups.git-tools = false;};
  noGitTools = cfg [gitToolsOff];
  noNativeGit = cfg [{programs.git.enable = false;}];
  restoredGit = cfg [gitToolsOff {providerTools.programs.git.enable = true;}];
  lazygitOnly = cfg [gitToolsOff {providerTools.programs.lazygit.enable = true;}];
  shellKeys = tools: cfg [(p.lib.selectPrograms {
    programs = lib.genAttrs ["zsh" "fish" "nushell"] (_: {
      enable = true;
      preferences = ["standardKeybindings" "projectSearch"];
    }) // {
      atuin.enable = tools;
      ghq.enable = tools;
      gwq.enable = false;
      fzf.enable = true;
    };
  })];
  keysWithTools = shellKeys true;
  keysWithoutTools = shellKeys false;
  shellsOff = graphical [{providerTools.programs = {fish.enable = false; nushell.enable = false;};}];
  shellToolsOff = graphical [{providerTools.programs = {
    lazygit.enable = false; nix-index.enable = false; starship.enable = false;
    eza.enable = false; zellij.enable = false; ghostty.enable = false;
  };}];
  deltaOff = cfg [{programs.delta.enable = false;}];
  deltaPackages = c: builtins.filter (pkg: pkg == c.programs.delta.finalPackage) c.home.packages;
  gitConfigured = c: c.xdg.configFile ? "git/config";
  gitBackup = c: c.home.activation ? backupExistingGitconfig;
  forcedAgents = cfg [{providerTools.groups.agents = true;}];
  noNetworkOrBrowsers = graphical [{providerTools.groups = {network = false; browsers = false;};}];
  noMedia = graphical [{providerTools.groups.media = false;}];
  restoredImv = graphical [{providerTools.groups.media = false; providerTools.programs.imv.enable = true;}];
  imageTypes = ["image/gif" "image/jpeg" "image/png" "image/webp"];
  fontChoice = {providerTools.programs.d2coding-nerd-font.enable = true;};
  desktopFont = graphical [fontChoice];
  wslFont = (fixture.home (spec // {environment = {wsl = true; graphical = false;}; homeModules = [fontChoice];})).config;
  individualOverrides = cfg [{providerTools.groups = {text = false; development = false; agents = false;};
    providerTools.programs = {bat.enable = true; codex.enable = true;};}];
  noSettings = cfg [{providerTools.programs = {glow.enable = false; powershell.enable = false;};}];
  noPaneru = (mac [{providerTools.programs.paneru.enable = false;}]).config.home-manager.users.example;
  noSystem = (fixture.linux {inherit (spec) system git; user = spec.user; environment.graphical = false;
    homeModules = [{providerTools.groups.system = false;}];
    systemModules = [{ users.users.example.isNormalUser = true; }];
  }).config;
  sys = (fixture.linux {}).config;
  linuxOff = graphical [desktopOff];
  macHome = m.home-manager.users.example;
  macNoAgents = (mac [{providerTools.groups.agents = false;}]).config;
  macOff = (mac [desktopOff]).config.home-manager.users.example;
  editable = c: c.providerTools.editableTargets;
  linkedZellij = cfg [{providerTools.programs.zellij.files.config.mode = "symlink";}];
  names = c: map lib.getName c.home.packages;
  casks = c: map (cask: cask.name) c.homebrew.casks;
  cliAgents = ["claude-code" "codex"];
  darwinAgentIds = cliAgents ++ ["chatgpt" "claude"];
  inventoryNames = c: map (r: r.packageName or r.identifier) (builtins.filter (r: r.selected && r.provider == "nix") c.providerTools.inventory);
in {
  shared = (row "ripgrep" c).selected && (row "bat" c).selected;
  cli = !(row "ghostty" c).selected && !(row "remmina" c).selected;
  agents = lib.all (id: (row id c).selected && (row id c).provider == "mise"
    && !(builtins.elem id (names c))) cliAgents
    && (miseTools c)."aqua:openai/codex" == "latest"
    && (miseTools c)."aqua:anthropics/claude-code" == "latest";
  version = (miseTools versioned)."aqua:openai/codex" == "0.100";
  optOut = !(row "codex" off).selected && !(builtins.elem "ripgrep" (names off)) && !off.programs.bat.enable;
  nativeOverride = !(row "bat" native).selected;
  gitFollowsSelection = !gitConfigured noGitTools && !gitBackup noGitTools
    && !gitConfigured noNativeGit && !gitBackup noNativeGit
    && gitConfigured restoredGit && gitBackup restoredGit;
  deltaFollowsConsumers = !noGitTools.programs.delta.enable && deltaPackages noGitTools == []
    && lib.all (c: c.programs.delta.enable && builtins.length (deltaPackages c) == 1) [restoredGit lazygitOnly c]
    && restoredGit.programs.delta.enableGitIntegration && !lazygitOnly.programs.delta.enableGitIntegration
    && lazygitOnly.programs.lazygit.settings.git.diffRenderers == [{command = "delta --paging=never";}]
    && deltaPackages deltaOff == [] && !(deltaOff.programs.lazygit.settings.git ? diffRenderers);
  commitizenSupply = let
    on = cfg [gitToolsOff {providerTools.programs = {commitizen.enable = true; lazygit.enable = true;};}];
    enabled = row "commitizen" on;
    installed = on.providerCommitizen.package;
    gitCzBinding = c: lib.any (command: command.command == "git cz") (c.programs.lazygit.settings.customCommands or []);
  in enabled.selected && enabled.packageName == "git-cz" && enabled.lockedVersion == installed.version
    && builtins.elem (toString installed) (map toString on.home.packages)
    && !(lib.any (r: r.id == "git-cz") on.providerTools.inventory)
    && gitCzBinding on && !gitCzBinding lazygitOnly
    && !(row "commitizen" lazygitOnly).selected && !(builtins.elem "git-cz" (names lazygitOnly));
  standaloneFlatpak = let
    selected = cfg [{providerTools.programs.flatpak.enable = true;}];
    supplied = row "flatpak" selected;
  in supplied.selected && supplied.deployment == "home" && builtins.elem "flatpak" (names selected);
  standardShellKeysFollowTools =
    keysWithTools.programs.fzf.historyWidget.zsh.command == ""
    && lib.hasInfix "atuin-search-vicmd" keysWithTools.programs.zsh.initContent
    && lib.hasInfix "configs_history" keysWithTools.programs.nushell.extraConfig
    && builtins.hasAttr "insert-ctrl-f" keysWithTools.programs.fish.binds
    && keysWithoutTools.programs.fzf.historyWidget.zsh.command == null
    && !(lib.hasInfix "configs_history" keysWithoutTools.programs.nushell.extraConfig)
    && !(builtins.hasAttr "insert-ctrl-f" keysWithoutTools.programs.fish.binds)
    && builtins.hasAttr "insert-ctrl-t" keysWithoutTools.programs.fish.binds;
  shellIntegrationsFollowSelection = let
    fish = linuxDesktop.programs.fish;
    nu = linuxDesktop.programs.nushell;
    toolHooks = programs: [
      (programs.fish.functions ? lg)
      (programs.fish.functions ? zellij)
      (lib.hasInfix "def --env lg" programs.nushell.extraConfig)
      (lib.hasInfix "def --wrapped zellij" programs.nushell.extraConfig)
    ];
  in lib.all (enabled: enabled) (toolHooks linuxDesktop.programs)
    && lib.all (enabled: !enabled) (toolHooks shellsOff.programs ++ toolHooks shellToolsOff.programs)
    && lib.hasInfix "fish_command_not_found" fish.interactiveShellInit
    && nu.settings.hooks ? command_not_found
    && lib.hasInfix "ghostty-shell-integration.fish" fish.interactiveShellInit
    && lib.hasInfix "init fish" fish.interactiveShellInit
    && lib.hasInfix "starship-nushell-config.nu" nu.extraConfig
    && fish.shellAliases ? ls && !(nu.shellAliases ? ls)
    && !((shellToolsOff.programs.nushell.settings.hooks or {}) ? command_not_found)
    && !shellsOff.programs.starship.enableFishIntegration
    && !shellsOff.programs.starship.enableNushellIntegration
    && lib.hasInfix "/mise/shims" fish.shellInit
    && lib.hasInfix "/mise/shims" nu.extraEnv
    && !(lib.hasInfix "/mise/shims" allOff.programs.fish.shellInit)
    && !(lib.hasInfix "/mise/shims" allOff.programs.nushell.extraEnv);
  settingsOnlyGhostty = ghosttyConfigOnly.programs.ghostty.enable
    && ghosttyConfigOnly.xdg.configFile."ghostty/config".source != null
    && !(builtins.elem "ghostty" (names ghosttyConfigOnly))
    && !(row "ghostty" ghosttyConfigOnly).selected;
  effectiveCasks = skipBrewSettings forcedCasks && (row "obsidian" forcedCasks).selected
    && (row "bettercap" forcedCasks).selected
    && forcedCasks.system.build.toplevel.drvPath != "";
  inactiveBrew = skipBrewSettings disabledBrew
    && !(lib.any (r: r.selected && builtins.elem r.provider ["homebrew" "mas"]) disabledBrew.providerTools.inventory)
    && lib.all (id: !(row id disabledBrew).selected && (row id disabledBrew).provider == "homebrew") cliAgents
    && disabledBrew.system.build.toplevel.drvPath != "";
  nativeInventory = let rows = builtins.filter (r: r.id == "bat") nativeBat.providerTools.inventory;
  in builtins.length rows == 1 && (row "bat" nativeBat).selected
    && (row "bat" nativeBat).source == "native-home" && (row "bat" nativeBat).deployment == "home";
  nativeBrewInventory = let rows = builtins.filter (r: r.id == "fd") directBrew.providerTools.inventory;
  in builtins.length rows == 1 && (row "fd" directBrew).selected
    && (row "fd" directBrew).source == "native-system" && (row "fd" directBrew).provider == "homebrew"
    && directBrew.system.build.toplevel.drvPath != "";
  inventoryDeployment = (row "chatgpt" m).deployment == "system"
    && (row "bettercap" m).deployment == "system"
    && (row "hello" m).deployment == "system"
    && (row "Example" m).deployment == "system"
    && (row "codex" c).deployment == "home";
  catalogOptions = !(p.lib.contract.programSelection ? agents);
  managerOptOut = !(builtins.elem "mise" (names (cfg [withoutAgents {providerTools.programs.mise.enable = false;}])));
  groupSelection = (row "ripgrep" c).selectionReason == "group";
  groupOverride = (miseTools allOff) == {} && !(allOff.home.activation ? providerChannel-mise);
  extra = (row "hello" extra).source == "native-home";
  complete = lib.all (n: builtins.elem n (inventoryNames c)) (names c);
  darwin = builtins.length m.homebrew.casks == 34 && builtins.length m.homebrew.brews == 6;
  darwinTrashAlias = let
    withAlias = (mac [(p.lib.selectPrograms {programs.trash.preferences = ["aliasRm"];})]).config.home-manager.users.example;
    withoutFiles = (mac [{providerTools.groups.files = false;}]).config.home-manager.users.example;
  in builtins.elem "trash" (names macHome) && !(macHome.home.shellAliases ? rm)
    && withAlias.home.shellAliases.rm == "trash"
    && !(builtins.elem "trash" (names withoutFiles)) && !(withoutFiles.home.shellAliases ? rm)
    && (row "trash-cli" c).selected && !(row "trash" c).selected;
  linuxIdleLock = linuxDesktop.services.hypridle.settings.listener == [{timeout = 900; on-timeout = "noctalia msg session lock";}]
    && (graphical [{services.hypridle.settings.listener = [];}]).services.hypridle.settings.listener == [];
  darwinAgents = lib.all (id: builtins.elem id (casks m) && (row id m).selected
    && (row id m).provider == "homebrew" && (row id m).deployment == "system"
    && !(builtins.elem id (names macHome)) && !(builtins.elem id (map lib.getName m.environment.systemPackages))) darwinAgentIds
    && (miseTools macHome) == {} && macHome.home.sessionVariables.DISABLE_AUTOUPDATER == "1";
  darwinAgentsOptOut = lib.all (id: !(builtins.elem id (casks macNoAgents)) && !(row id macNoAgents).selected) darwinAgentIds;
  settingsOnly = builtins.elem "ghostty" (map (x: x.name) settingsOff.homebrew.casks) && !settingsOff.home-manager.users.example.programs.ghostty.enable;
  appOptOut = !(builtins.elem "ghostty" (map (x: x.name) appOff.homebrew.casks)) && !appOff.home-manager.users.example.programs.ghostty.enable;
  hostExceptions = lib.any (r: r.provider == "mas" && r.id == "Example") m.providerTools.inventory
    && lib.any (r: r.id == "mas" && r.source == "native-system") m.providerTools.inventory
    && lib.any (r: r.id == "hello" && r.source == "native-system") m.providerTools.inventory;
  sourceObjects = p.lib.programCatalog.ripgrep.owner == "modules/programs/text/ripgrep.nix"
    && p.lib.programCatalog.chatgpt.owner == "modules/programs/agents/chatgpt.nix"
    && p.lib.programCatalog.codex.owner == "modules/programs/agents/codex.nix"
    && p.lib.programCatalog.ghostty.defaults == {linux = "nix"; darwin = "homebrew";};
  groupSubset = !(row "remmina" noNetworkOrBrowsers).selected
    && !(builtins.elem "remmina" (names noNetworkOrBrowsers))
    && (row "ghostty" noNetworkOrBrowsers).selected
    && !(builtins.elem "firefox" (names noNetworkOrBrowsers))
    && !(noNetworkOrBrowsers.xdg.mimeApps.defaultApplications ? "text/html");
  mediaBindings = !(builtins.elem "imv" (names noMedia))
    && builtins.elem "imv" (names restoredImv)
    && lib.all (mime: !(builtins.hasAttr mime noMedia.xdg.mimeApps.defaultApplications)
      && !(builtins.hasAttr mime restoredImv.xdg.mimeApps.defaultApplications)) imageTypes;
  groupOptIn = (row "bat" individualOverrides).selected && builtins.elem "bat" (names individualOverrides)
    && !(row "ripgrep" individualOverrides).selected && !(builtins.elem "ripgrep" (names individualOverrides));
  individualDependency = (row "codex" individualOverrides).selected && (row "mise" individualOverrides).selected
    && builtins.elem "mise" (names individualOverrides) && !(row "claude-code" individualOverrides).selected;
  consumerFontChoice = (row "d2coding-nerd-font" desktopFont).selectionReason == "program"
    && !(row "d2coding-nerd-font" linuxDesktop).selected
    && (row "d2coding-nerd-font" linuxDesktop).group == "fonts"
    && (row "d2coding-nerd-font" desktopFont).selected && (row "d2coding-nerd-font" wslFont).selected
    && !(row "d2coding-nerd-font" c).selected;
  directoryGroups = lib.all (entry:
    entry.group == builtins.elemAt (lib.splitString "/" entry.owner) 2
    && builtins.hasAttr entry.group c.providerTools.groups)
    (builtins.attrValues p.lib.programCatalog)
    && builtins.attrNames c.providerTools.groups
      == lib.sort builtins.lessThan (lib.unique (map (entry: entry.group) (builtins.attrValues p.lib.programCatalog)))
    && (row "ghostty" linuxDesktop).group == "terminal-emulators"
    && (row "zellij" linuxDesktop).group == "terminal-multiplexers"
    && (row "ghostty" linuxDesktop).selectionReason == "group"
    && (row "zellij" restoredZellij).selectionReason == "program";
  terminalOptOut = (row "powershell" noEmulators).group == "shell" && (row "powershell" noEmulators).selected
    && noEmulators.home.file ? ".local/share/powershell/Modules/Pester/5.7.1"
    && !(row "ghostty" noEmulators).selected && !(row "wezterm" noEmulators).selected
    && (row "zellij" noEmulators).selected && (row "tmux" noEmulators).selected
    && (row "ghostty" noMultiplexers).selected && !(row "zellij" noMultiplexers).selected;
  individualOverGroup = (row "zellij" restoredZellij).selected
    && builtins.elem "zellij" (names restoredZellij)
    && !(row "tmux" restoredZellij).selected;
  forcedGroupEligibility = (row "zellij" forcedHome.config).selected
    && !(row "ghostty" forcedHome.config).selected
    && !(row "chatgpt" forcedHome.config).selected
    && !(row "ripgrep" forcedHome.config).selected
    && forcedHome.activationPackage.drvPath != "";
  groupDependency = (row "mise" noGitTools).selected && builtins.elem "mise" (names noGitTools)
    && !(row "git" noGitTools).selected && (row "codex" noGitTools).selected;
  miseGroup = !(row "mise" allOff).selected
    && (row "mise" packageManagers).selectionReason == "group"
    && !(builtins.elem "mise" packageManagers.providerTools.channels.active)
    && (row "mise" noGitTools).selectionReason == "dependency";
  agentGroupOverride = (miseTools allOff) == {}
    && !(allOff.home.activation ? providerChannel-mise)
    && (row "codex" forcedAgents).selected;
  nativeService = (row "paneru" macHome).selected && !noPaneru.services.paneru.enable
    && !(row "paneru" noPaneru).selected;
  systemGroup = sys.programs.nix-ld.enable && (row "nix-ld" sys).selected
    && (row "nix-ld" sys).deployment == "system" && !(row "nix-ld" c).available
    && !noSystem.programs.nix-ld.enable && !(row "nix-ld" noSystem).selected;
  reusablePreferences = let
    withChoices = programs: modules: cfg ([ (p.lib.selectPrograms {inherit programs;}) ] ++ modules);
    fzf.preferences = ["reverseBorder"];
    preferred = withChoices {inherit fzf;} [];
    base = c.programs.fzf.defaultOptions;
    profile = ".config/powershell/profile.ps1";
    supplied = withChoices {powershell.files.profile.source = profileSource;} [];
  in !(c.home.file ? ${profile})
    && supplied.home.file.${profile}.enable && toString supplied.home.file.${profile}.source == toString profileSource
    && preferred.programs.fzf.defaultOptions == ["--height=40%" "--layout=reverse" "--border" "--color=16,fg+:-1,border:8"]
    && builtins.filter (o: !(builtins.elem o ["--layout=reverse" "--border"])) preferred.programs.fzf.defaultOptions == base
    && (withChoices {inherit fzf;} [{programs.fzf.defaultOptions = ["--cycle"];}]).programs.fzf.defaultOptions == ["--cycle"];
  glowStyle = let
    select = enable: p.lib.selectPrograms {programs.glow = {inherit enable; preferences = ["lightStyle"];};};
    linux = cfg [(select true)];
    darwin = (mac [(select true)]).config.home-manager.users.example;
    disabled = cfg [(select false)];
    overridden = cfg [(select true) ({pkgs,...}: {providerGlow.package = pkgs.hello;})];
    xdg = "glow/glow.yml";
    library = "Library/Preferences/glow/glow.yml";
  in linux.providerTools.catalogInventory.glow.selected && darwin.providerTools.catalogInventory.glow.selected
    && !disabled.providerTools.catalogInventory.glow.selected
    && lib.all (c: (row "glow" c).lockedVersion == c.providerGlow.package.version
      && builtins.elem (toString c.providerGlow.package) (map toString c.home.packages)) [linux darwin]
    && (row "glow" overridden).packageName == "hello"
    && (row "glow" overridden).lockedVersion == overridden.providerGlow.package.version
    && linux.xdg.configFile.${xdg}.enable && !(linux.home.file ? ${library})
    && darwin.xdg.configFile.${xdg}.enable && darwin.home.file.${library}.enable
    && darwin.xdg.configFile.${xdg}.source == darwin.home.file.${library}.source
    && !(disabled.xdg.configFile ? ${xdg}) && !(c.xdg.configFile ? ${xdg});
  inactiveSettings = !(noSettings.xdg.configFile ? "glow/glow.yml")
    && !(noSettings.home.file ? ".local/share/powershell/Modules/Pester/5.7.1");
  arm = (miseTools (fixture.linux {system="aarch64-linux";}).config.home-manager.users.example) == (miseTools c);
  font = p.lib.programCatalog.font-hack-nerd-font.kind == "font";
  supplierPlatforms = p.lib.programCatalog.codex.providers.mise.platforms == p.lib.channels.mise.platforms
    && p.lib.programCatalog.bettercap.providers.homebrew.platforms == ["aarch64-darwin"];
  distinct = p.lib.programCatalog ? claude && p.lib.programCatalog ? claude-code;
  linuxWritable = builtins.length (editable linuxDesktop) == 4;
  darwinWritable = builtins.length (editable macHome) == 5;
  linuxDisabledWritable = editable linuxOff == [".zshrc.local"] && !linuxOff.programs.zellij.enable
    && !linuxOff.programs.ghostty.enable && !linuxOff.programs.wezterm.enable;
  darwinDisabledWritable = editable macOff == [".paneru.lua" ".zshrc.local"] && !macOff.programs.zellij.enable
    && !macOff.programs.ghostty.enable && !macOff.programs.wezterm.enable;
  ghosttySettingsWritable = !(builtins.elem ("/Users/" + "example/.config/ghostty/config")
    (editable settingsOff.home-manager.users.example));
  explicitWritableOptOut = linkedZellij.xdg.configFile."zellij/config.kdl".enable
    && !(builtins.elem ("/home/" + "example/.config/zellij/config.kdl") (editable linkedZellij));
  miseRemainsLinked = c.xdg.configFile."mise/conf.d/10-provider.toml".enable
    && !(builtins.elem ("/home/" + "example/.config/mise/conf.d/10-provider.toml") (editable c));
}'''
r = evaluate(positive)
assert r.returncode == 0, r.stderr
results = json.loads(r.stdout)
assert all(results.values()), results
print(f'✓ programs: {len(results)} selection/inventory probes')
# INV unixlike/package-ownership
refusals = [
    ('package-name exclusions', '(home [{providerTools.excludedPackages=["ripgrep"];}]).activationPackage.drvPath', 'excludedPackages'),
    ('separate agent selector', '(home [{providerTools.agents.enable=false;}]).activationPackage.drvPath', 'providerTools.agents'),
    ('duplicate Home package', '(home [({pkgs,...}: {home.packages=[pkgs.ripgrep];})]).activationPackage.drvPath', 'INV unixlike/package-ownership'),
    ('duplicate NixOS package', '(fixture.linux {systemModules=[({pkgs,...}: {_file="host/packages.nix"; config.environment.systemPackages=[pkgs.ripgrep];})];}).config.system.build.toplevel.drvPath', 'INV unixlike/package-ownership'),
    ('duplicate Darwin package', '(fixture.mac {systemModules=[({pkgs,...}: {_file="host/packages.nix"; config.environment.systemPackages=[pkgs.ripgrep];})];}).config.system.build.toplevel.drvPath', 'INV unixlike/package-ownership'),
    ('profile is not a directory group', '(home [{providerTools.groups.desktop = true;}]).activationPackage.drvPath', 'providerTools.groups.desktop'),
    ('empty version', '(home [{providerTools.programs.codex.version = "";}]).activationPackage.drvPath', 'not of type'),
    ('duplicate catalog definition', """
      (p.lib.extend {programs = [p.lib.programs.ripgrep];}).programCatalog.ripgrep.group
    """, 'duplicate definition for ripgrep'),
    ('duplicate Nix/Homebrew', """
      ((mac []).extendModules {
        modules = [{homebrew.brews = ["fd"];}];
      }).config.system.build.toplevel.drvPath
    """, 'duplicate Nix/Homebrew ownership: fd'),
    ('duplicate Nix/Homebrew cask', """
      ((mac []).extendModules {
        modules = [({pkgs,...}: {environment.systemPackages = [pkgs.codex];})];
      }).config.system.build.toplevel.drvPath
    """, 'duplicate Nix/Homebrew ownership: codex'),
    ('system duplicate', '((fixture.linux {}).extendModules {modules=[({pkgs,...}: {environment.systemPackages=[pkgs.codex];})];}).config.system.build.toplevel.drvPath', 'duplicate Nix/channel ownership'),
    ('Darwin Nix Ghostty', '(mac [{providerTools.programs.ghostty.provider="nix";}]).system.drvPath', 'unsupported supplier platform'),
]
for agent in ['claude-code', 'codex']:
    override = f'{{providerTools.programs.{agent}.provider = "nix";}}'
    refusals.extend([
        (f'Linux Nix {agent}', f'(home [{override}]).activationPackage.drvPath', 'not of type'),
        (f'Darwin Nix {agent}', f'(mac [{override}]).system.drvPath', 'not of type'),
    ])
for label, module, message in [
    ('unknown group', '{providerTools.groups.not-a-program-group = true;}', 'providerTools.groups.not-a-program-group'),
    ('unknown ID', '{providerTools.programs.unknown.enable = true;}', 'unknown program ID'),
    ('unknown supplier', '{providerTools.programs.codex.provider = "unknown";}', 'not of type'),
    ('Linux Homebrew Codex', '{providerTools.programs.codex.provider = "homebrew";}', 'unsupported supplier platform for codex'),
    ('unsupported platform', '{providerTools.programs.chatgpt.enable = true;}', 'unsupported platform'),
    ('supplier platform', '{providerTools.programs.bettercap.provider = "homebrew";}', 'unsupported supplier platform'),
    ('class unavailable', '{providerTools.programs.remmina.enable = true;}', 'remmina requires a host class from linuxGraphical'),
    ('system class unavailable', '{providerTools.programs.nix-ld.enable = true;}', 'nix-ld requires a host class from nixos'),
    ('Nix version', '{providerTools.programs.ripgrep.version = "99";}', 'does not accept a version'),
    ('duplicate Nix/mise', '({pkgs,...}: {home.packages = [pkgs.codex];})', 'duplicate Nix/mise ownership'),
]:
    refusals.append((label, f'(home [{module}]).activationPackage.drvPath', message))
for label, expression, message in refusals:
    r = evaluate(expression)
    assert r.returncode and message in r.stderr, (label, r.stdout, r.stderr)
print(f'✓ programs: {len(refusals)} refusal probes')
# Exercise the actual rendered activation command with a fake installer. No
# tool download or real activation occurs. Keep the writable local file intact.
r = evaluate('(cfg []).home.activation.providerChannel-mise.data')
assert r.returncode == 0, r.stderr
script = json.loads(r.stdout)
import re
match = re.search(r'/nix/store/[^\s]+/bin/mise', script)
assert match, script
assert "MISE_SYSTEM_CONFIG_FILE=" in script and "provider-empty-mise-system.toml" in script
with tempfile.TemporaryDirectory() as directory:
    directory = Path(directory)
    local = directory / 'config.toml'
    local.write_text('[tools]\njq = "latest"\n')
    old = directory / 'installs/old/version'
    old.mkdir(parents=True)
    fake = directory / 'mise'
    fake.write_text('#!/bin/sh\nprintf "%s\\n" "$*" >> "$PROBE_LOG"\nexit "${PROBE_EXIT:-0}"\n')
    fake.chmod(0o755)
    probe = script.replace(match.group(), str(fake))
    env = os.environ | {'HOME': str(directory), 'PROBE_LOG': str(directory / 'calls')}
    for code in [0, 7]:
        r = subprocess.run(['sh', '-c', probe], env=env | {'PROBE_EXIT': str(code)}, capture_output=True, text=True)
        assert (r.returncode == 0) == (code == 0), r
        if code:
            assert 'failed to install' in r.stderr and 'codex' in r.stderr
    assert local.read_text() == '[tools]\njq = "latest"\n' and old.is_dir()
    calls = (directory / 'calls').read_text().splitlines()
    assert calls == ['--cd / install'] * 2, calls
print('✓ mise lifecycle: install only, failure propagation and preservation')

# Run the rendered PATH contribution with inherited shims deliberately first.
r = evaluate('(cfg []).programs.zsh.initContent')
assert r.returncode == 0, r.stderr
init = json.loads(r.stdout)
path_line = next(line.strip() for line in init.splitlines() if '/mise/shims' in line and 'path=' in line)
with tempfile.TemporaryDirectory() as directory:
    directory = Path(directory)
    managed, shims = directory / 'nix/bin', directory / 'mise/shims'
    managed.mkdir(parents=True)
    shims.mkdir(parents=True)
    for folder, name, output in [(managed, 'node', 'nix'), (shims, 'node', 'mise'), (shims, 'claude', 'claude')]:
        command = folder / name
        command.write_text(f'#!/bin/sh\necho {output}\n')
        command.chmod(0o755)
    line = path_line.replace(str(Path('/home') / 'example' / '.local/share/mise/shims'), str(shims))
    r = subprocess.run([shutil.which('zsh'), '-f', '-c', line + '; node; claude'],
        env=os.environ | {'PATH': f'{shims}:{managed}:/usr/bin:/bin'}, text=True, capture_output=True)
    assert r.returncode == 0 and r.stdout.splitlines() == ['nix', 'claude'], r
print('✓ mise PATH: Nix priority, available supplementary command')
