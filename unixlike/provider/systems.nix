# Native systems supported by provider tooling and public constructors.
# Composition witnesses evaluate on any verification system. A provider check
# realizes only artifacts it owns; consumer host builds are separate.
_: {
  systems = (import ../api/supply-schema.nix).platforms;
}
