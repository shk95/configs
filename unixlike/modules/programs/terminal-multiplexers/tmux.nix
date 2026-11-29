import ../../../api/define-program.nix {
  id = "tmux";
  group = "terminal-multiplexers";
  supply = {
    providers.nix = {
      identifier = "tmux";
      packageOnly = true;
    };
  };
}
