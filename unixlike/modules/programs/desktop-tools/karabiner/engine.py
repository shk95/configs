"""Karabiner settings projection and native application.

INV unixlike/host-written-payload-projected
"""
import json
import os
from pathlib import Path
import subprocess
import sys
import uuid


class Refusal(Exception):
    pass


class Unavailable(Refusal):
    pass


CONCERN = Path(__file__).resolve().parent


def pairs(items):
    result = {}
    for key, value in items:
        if key in result:
            raise Refusal("duplicate JSON object key")
        result[key] = value
    return result


def decode(raw):
    try:
        result = json.loads(raw.decode("utf-8", errors="strict"), object_pairs_hook=pairs,
                          parse_constant=lambda _: (_ for _ in ()).throw(Refusal("nonfinite JSON number")))
        # JSON escape sequences must also decode to representable UTF-8.
        encoded(result)
        return result
    except (UnicodeError, ValueError) as error:
        raise Refusal("invalid UTF-8/JSON") from error


def encoded(value):
    return (json.dumps(value, ensure_ascii=False, sort_keys=True, indent=2, allow_nan=False) + "\n").encode("utf-8")


CONTRACT = decode((CONCERN / "units.json").read_bytes())


def exact(value, keys):
    return isinstance(value, dict) and set(value) == set(keys)


def nix_representable(value):
    # Nix consumes documents and managed projections, not raw runtime siblings.
    # Boolean is separate from Python's integer subtype relationship.
    if type(value) is int:
        if not -(1 << 63) <= value < (1 << 63):
            raise Refusal("JSON integer outside Nix signed 64-bit range")
    elif isinstance(value, str):
        if "\x00" in value:
            raise Refusal("JSON string contains Nix-unrepresentable NUL")
    elif isinstance(value, dict):
        for key, child in value.items():
            nix_representable(key)
            nix_representable(child)
    elif isinstance(value, list):
        for child in value:
            nix_representable(child)


def validate_settings(unit, settings):
    nix_representable(settings)
    u = CONTRACT["units"][unit]
    valid = False
    if unit == "karabiner":
        valid = (exact(settings, u["parents"]) and isinstance(settings["global"], dict)
                 and not any(k in settings["global"] for k in u["obsoleteGlobalKeys"])
                 and all(k not in settings["global"] or type(settings["global"][k]) is bool for k in u["globalBooleanKeys"])
                 and isinstance(settings["profiles"], list) and len(settings["profiles"]) >= u["profilesMinimum"]
                 and all(isinstance(p, dict) for p in settings["profiles"]))
        if valid:
            valid = all(bool(settings[k]) for k in u["requiredNonemptyObjects"])
            for profile in settings["profiles"]:
                valid = valid and bool(profile)
                for field, kind in [("profileStringKeys", str), ("profileBooleanKeys", bool),
                                    ("profileArrayKeys", list), ("profileObjectKeys", dict)]:
                    valid = valid and all(k not in profile or type(profile[k]) is kind for k in u[field])
                valid = valid and all(k not in profile or bool(profile[k]) for k in u["unstableEmptyProfileKeys"])
                if "complex_modifications" in profile:
                    complex_settings = profile["complex_modifications"]
                    valid = valid and isinstance(complex_settings, dict)
                    if isinstance(complex_settings, dict) and "rules" in complex_settings:
                        rules = complex_settings["rules"]
                        valid = valid and isinstance(rules, list) and len(rules) >= u["complexRulesMinimum"] and all(isinstance(r, dict) for r in rules)
    else:
        if exact(settings, [u["parent"]]) and exact(settings[u["parent"]], u["entries"]):
            valid = True
            for e in settings[u["parent"]].values():
                valid = valid and (exact(e, u["entryKeys"]) and type(e["enabled"]) is bool
                                  and exact(e["value"], u["valueKeys"]) and e["value"]["type"] == u["valueType"]
                                  and isinstance(e["value"]["parameters"], list)
                                  and len(e["value"]["parameters"]) == u["parameterCount"]
                                  and all(type(n) is int and u["parameterMinimum"] <= n <= u["parameterMaximum"]
                                          for n in e["value"]["parameters"]))
    if not valid:
        raise Refusal("unsupported " + unit + " settings shape")
    return settings


def document(unit, raw):
    d = decode(raw)
    nix_representable(d)
    if (not exact(d, ["formatVersion", "source", "settings"])
            or type(d["formatVersion"]) is not int or d["formatVersion"] != CONTRACT["formatVersion"]
            or d["source"] not in ["host", "configs"] or not isinstance(d["settings"], dict)):
        raise Refusal("unsupported settings document envelope")
    if d["source"] == "host":
        validate_settings(unit, d["settings"])
    return d


def project(unit, value):
    u = CONTRACT["units"][unit]
    if not isinstance(value, dict):
        raise Refusal("reader did not return an object")
    if unit == "karabiner":
        result = {k: value[k] for k in u["parents"] if k in value}
    else:
        parent = value.get(u["parent"])
        if not isinstance(parent, dict):
            raise Refusal("required hotkey parent absent")
        result = {u["parent"]: {k: parent[k] for k in u["entries"] if k in parent}}
    return validate_settings(unit, result)


def defaults(unit):
    filename = "karabiner.json" if unit == "karabiner" else "symbolic-hotkeys.json"
    return validate_settings(unit, decode((CONCERN / filename).read_bytes()))


def reader_for(unit, args):
    if unit == "karabiner":
        return {"kind": "file", "path": str(Path(args.host or Path.home() / ".config/karabiner/karabiner.json").absolute())}
    if args.hotkeys_host:
        return {"kind": "file", "path": str(Path(args.hotkeys_host).absolute())}
    return {"kind": "defaults", "domain": "com.apple.symbolichotkeys", "defaults": "/usr/bin/defaults", "plutil": "/usr/bin/plutil"}


def read_reader(reader):
    if reader.get("kind") == "file" and exact(reader, ["kind", "path"]):
        try:
            raw = Path(reader["path"]).read_bytes()
        except OSError as error:
            raise Unavailable("reader unavailable") from error
    elif reader == {"kind": "defaults", "domain": "com.apple.symbolichotkeys", "defaults": "/usr/bin/defaults", "plutil": "/usr/bin/plutil"}:
        if sys.platform != "darwin":
            raise Unavailable("native Darwin reader unavailable")
        try:
            raw_plist = subprocess.run([reader["defaults"], "export", reader["domain"], "-"], check=True, capture_output=True).stdout
            raw = subprocess.run([reader["plutil"], "-convert", "json", "-o", "-", "-"], input=raw_plist, check=True, capture_output=True).stdout
        except (OSError, subprocess.CalledProcessError) as error:
            raise Unavailable("native defaults/plutil reader unavailable") from error
    else:
        raise Refusal("invalid reader binding")
    return decode(raw)


def adapter_replace(path, raw):
    # Application is separately invoked by Home Manager. Unlike capture Save,
    # its destination is the app target. Fixtures pass disposable explicit paths.
    p = Path(path)
    if p.is_symlink() or (p.exists() and (not p.is_file() or p.stat().st_nlink != 1)):
        raise Refusal("adapter target must be an unaliased regular file")
    p.parent.mkdir(parents=True, exist_ok=True)
    p = p.absolute()
    if p.parent.resolve() != p.parent:
        raise Refusal("adapter target parent must be canonical")
    fd = os.open(p.parent, os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW)
    temporary = ".darwin-apply-" + uuid.uuid4().hex
    try:
        out = os.open(temporary, os.O_WRONLY | os.O_CREAT | os.O_EXCL | os.O_NOFOLLOW, 0o600, dir_fd=fd)
        with os.fdopen(out, "wb") as stream:
            stream.write(raw)
            stream.flush()
            os.fsync(stream.fileno())
        os.replace(temporary, p.name, src_dir_fd=fd, dst_dir_fd=fd)
    finally:
        try:
            os.unlink(temporary, dir_fd=fd)
        except FileNotFoundError:
            pass
        os.close(fd)


def adapt(args):
    if len(args.unit) != len(args.settings) or len(set(args.unit)) != len(args.unit):
        raise Refusal("unique unit/settings pairs required")
    if not args.unit:
        return 0
    prepared = []
    for unit, settings_path in zip(args.unit, args.settings):
        wanted = validate_settings(unit, decode(Path(settings_path).read_bytes()))
        reader = reader_for(unit, args)
        if unit == "karabiner" and not Path(reader["path"]).exists():
            observed = {}
        else:
            observed = read_reader(reader)
        if not isinstance(observed, dict):
            raise Refusal("adapter input must be an object")
        try:
            matches = encoded(project(unit, observed)) == encoded(wanted)
        except Refusal:
            matches = False
        prepared.append((unit, wanted, observed, reader, matches))
    if args.command == "check":
        for unit, _, _, reader, matches in prepared:
            if not matches and unit == "karabiner" and not Path(reader["path"]).exists():
                print(f"karabiner: this host has no {reader['path']}")
            else:
                print(unit + (": matches" if matches else ": drift"))
        return 0 if all(p[4] for p in prepared) else 1
    results = []
    hotkeys_written = False
    for index, (unit, wanted, observed, reader, matches) in enumerate(prepared):
        try:
            if matches:
                results.append({"unit": unit, "state": "unchanged"})
                continue
            if unit == "karabiner":
                merged = {**observed, **wanted}
                adapter_replace(args.target or reader["path"], encoded(merged))
            elif args.hotkeys_host:
                if not args.hotkeys_target:
                    raise Refusal("synthetic hotkey reader requires explicit synthetic target")
                parent = CONTRACT["units"][unit]["parent"]
                existing = observed.get(parent, {})
                if not isinstance(existing, dict):
                    raise Refusal("hotkey parent must be an object")
                merged = {**observed, parent: {**existing, **wanted[parent]}}
                adapter_replace(args.hotkeys_target, encoded(merged))
            else:
                parent = CONTRACT["units"][unit]["parent"]
                existing = observed.get(parent, {})
                if not isinstance(existing, dict):
                    raise Refusal("hotkey parent must be an object")
                for entry in CONTRACT["units"][unit]["entries"]:
                    value = wanted[parent][entry]
                    if encoded(existing.get(entry)) == encoded(value):
                        continue
                    plist = subprocess.run(["/usr/bin/plutil", "-convert", "xml1", "-o", "-", "-"], input=encoded(value), capture_output=True, check=True).stdout
                    subprocess.run(["/usr/bin/defaults", "write", "com.apple.symbolichotkeys", parent, "-dict-add", entry, plist.decode("utf-8")], check=True, capture_output=True)
                    hotkeys_written = True
            results.append({"unit": unit, "state": "completed"})
        except (Refusal, OSError, subprocess.CalledProcessError) as error:
            results.append({"unit": unit, "state": "incomplete"})
            results.extend({"unit": later[0], "state": "incomplete"} for later in prepared[index + 1:])
            print(encoded({"results": results, "error": str(error)}).decode(), end="")
            return 1
    if hotkeys_written:
        activate = "/System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings"
        try:
            subprocess.run([activate, "-u"], capture_output=True, check=True)
        except (OSError, subprocess.CalledProcessError):
            print("warning: preferences written; reload unavailable, logout applies them", file=sys.stderr)
    print(encoded({"results": results}).decode(), end="")
    return 0
