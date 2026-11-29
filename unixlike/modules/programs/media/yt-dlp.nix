import ../../../api/define-program.nix {
  id = "yt-dlp";
  group = "media";
  supply = {
    providers.nix = {
      identifier = "yt-dlp";
      packageOnly = true;
    };
  };
}
