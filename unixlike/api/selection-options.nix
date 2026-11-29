{lib}: {
  group = name:
    lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Select supported programs in the ${name} group.";
    };
  program = {
    suppliers,
    enable,
    provider,
  }: {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = enable;
    };
    provider = lib.mkOption {
      type = lib.types.enum suppliers;
      default = provider;
    };
    capture = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Offer capture for this program’s selected editable settings.";
    };
    version = lib.mkOption {
      type = lib.types.nullOr lib.types.nonEmptyStr;
      default = null;
    };
  };
}
