let
  safePath = path:
    builtins.isString path
    && builtins.all (part: !(builtins.elem part ["" "." ".."]))
    (builtins.filter builtins.isString (builtins.split "/" path));
  validTarget = target:
    builtins.isAttrs target
    && builtins.elem (builtins.attrNames target) [["home"] ["xdg"]]
    && safePath (target.home or target.xdg);
  validSource = path:
    builtins.isPath path && builtins.pathExists path && !(builtins.pathExists (toString path + "/."));
  modes = ["symlink" "editable"];
  validFile = file:
    builtins.isAttrs file
    && builtins.removeAttrs file ["target" "source" "mode" "when" "adapter"] == {}
    && (
      if file ? adapter
      then builtins.isFunction file.adapter && builtins.removeAttrs file ["adapter" "when"] == {}
      else builtins.isFunction (file.target or null) || validTarget (file.target or null)
    )
    && builtins.elem (file.mode or "symlink") modes
    && (!(file ? source) || validSource file.source)
    && (!(file ? when) || builtins.isFunction file.when);
in {inherit validTarget validSource modes validFile;}
