# Unix-like provider

The Unix-like flake supplies the program catalog and composes NixOS,
nix-darwin and standalone Home Manager outputs for a consumer. A machine
selects host-owned profiles. The provider sets the [state versions](../../unixlike/modules/environments/state-versions.nix).
Review persistent service data before adopting a different NixOS baseline.

- The [host API](../../unixlike/host-api/README.md) describes supported targets,
  profile selection and inspection of a machine's evaluated settings.
- The [program API](../../unixlike/api/README.md) describes suppliers,
  preferences, editable files and catalog extensions.
- The [release declaration](../../unixlike/release.json) records compatibility
  and migration requirements. Installed generations and machine-specific
  adoption evidence belong to the consuming repository.
