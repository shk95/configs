{
  platforms = ["x86_64-linux" "aarch64-linux" "aarch64-darwin"];
  platformFamily = system:
    if builtins.match ".*-darwin" system != null
    then "darwin"
    else "linux";
}
