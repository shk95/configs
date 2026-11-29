#!/usr/bin/env python3
"""Synthetic capture/apply and pure Nix consumer-validation fixtures.

INV unixlike/host-written-payload-projected
"""
import argparse
import contextlib
import copy
import importlib.util
import io
import json
import sys
from pathlib import Path
import subprocess
import tempfile

DOMAIN = Path(__file__).resolve().parents[2]
SPEC = importlib.util.spec_from_file_location("capture", DOMAIN / "modules/programs/desktop-tools/karabiner/engine.py")
c = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(c)


def refuses(function, kind=c.Refusal):
    try:
        function()
    except kind:
        return
    raise AssertionError("expected refusal")


def quiet(function):
    with contextlib.redirect_stdout(io.StringIO()) as output:
        status = function()
    return status, output.getvalue()


def test(work):
    host = work / "observed.json"
    hotkeys = work / "observed-hotkeys.json"
    desired = c.defaults("karabiner")
    wanted_hotkeys = c.defaults("symbolic-hotkeys")
    c.validate_settings("karabiner", desired)
    c.validate_settings("symbolic-hotkeys", wanted_hotkeys)
    # Exercise capture of a customised profile independently of the example.
    desired["profiles"][0]["virtual_hid_keyboard"] = {"keyboard_type_v2": "ansi"}
    desired["profiles"][0]["complex_modifications"] = {
        "rules": [{
            "description": "Synthetic remap",
            "manipulators": [{
                "type": "basic",
                "from": {"key_code": "f13", "modifiers": {"optional": ["any"]}},
                "to": [{"key_code": "f14"}],
            }],
        }],
    }
    wanted_hotkeys["AppleSymbolicHotKeys"]["60"]["enabled"] = True
    host.write_bytes(c.encoded({**desired, "unmanaged": {"runtime": True, "nul": "x\x00", "integer": 1 << 63}, "runtime\x00key": "excluded"}))
    observed_hotkeys = copy.deepcopy(wanted_hotkeys)
    observed_hotkeys["AppleSymbolicHotKeys"]["7"] = {"enabled": True, "value": None, "runtime": [-((1 << 63) + 1), "\x00"]}
    observed_hotkeys["runtime"] = {"outside\x00key": "\x00", "integer": 1 << 63}
    hotkeys.write_bytes(c.encoded(observed_hotkeys))
    first = work / "karabiner-document.json"
    second = work / "hotkey-document.json"

    def projection(unit, command, source):
        args = [sys.executable, "-B", c.CONCERN / "adapter.py", "--projection", unit,
                "--host", host, "--hotkeys-host", hotkeys, command]
        return subprocess.run(args, input=source, capture_output=True, check=True).stdout

    def observed(unit):
        baseline = c.encoded({"formatVersion": 1, "source": "configs", "settings": {}})
        return projection(unit, "encode", projection(unit, "observe", baseline))
    first.write_bytes(observed("karabiner"))
    second.write_bytes(observed("symbolic-hotkeys"))
    assert c.document("karabiner", first.read_bytes())["settings"] == desired
    assert c.document("symbolic-hotkeys", second.read_bytes())["settings"] == wanted_hotkeys
    assert projection("karabiner", "encode", projection("karabiner", "decode", first.read_bytes())) == first.read_bytes()

    # Host/configs ownership and dormant recovery data, false disable, required
    # parents/entries, app-normalized empties and valid native-tested nested empties.
    dormant = {"formatVersion": 1, "source": "configs", "settings": {"dormant": {"arbitrary": None}}}
    assert c.document("karabiner", c.encoded(dormant)) == dormant
    dormant["source"] = "host"
    refuses(lambda: c.document("karabiner", c.encoded(dormant)))
    valid_empty = copy.deepcopy(desired)
    rule = valid_empty["profiles"][0]["complex_modifications"]["rules"][0]
    rule["description"] = ""
    rule["manipulators"][0]["from"]["modifiers"]["optional"] = []
    rule["manipulators"][0]["parameters"] = {}
    c.validate_settings("karabiner", valid_empty)
    valid_disable = copy.deepcopy(wanted_hotkeys)
    valid_disable["AppleSymbolicHotKeys"]["60"]["enabled"] = False
    c.validate_settings("symbolic-hotkeys", valid_disable)
    bad_settings = []
    for parent, value in [("global", {}), ("global", None), ("profiles", []), ("profiles", [{}]), ("profiles", [None])]:
        v = copy.deepcopy(desired)
        v[parent] = value
        bad_settings.append(("karabiner", v))
    for key in c.CONTRACT["units"]["karabiner"]["unstableEmptyProfileKeys"]:
        v = copy.deepcopy(desired)
        v["profiles"][0][key] = [] if key in c.CONTRACT["units"]["karabiner"]["profileArrayKeys"] else {}
        bad_settings.append(("karabiner", v))
    v = copy.deepcopy(desired)
    del v["global"]
    bad_settings.append(("karabiner", v))
    for entry, value in [("60", None), ("61", "deleted")]:
        v = copy.deepcopy(wanted_hotkeys)
        v["AppleSymbolicHotKeys"][entry] = value
        bad_settings.append(("symbolic-hotkeys", v))
    v = copy.deepcopy(wanted_hotkeys)
    del v["AppleSymbolicHotKeys"]["60"]
    bad_settings.append(("symbolic-hotkeys", v))
    for number in [-9223372036854775809, 9223372036854775808]:
        v = copy.deepcopy(wanted_hotkeys)
        v["AppleSymbolicHotKeys"]["60"]["value"]["parameters"][0] = number
        bad_settings.append(("symbolic-hotkeys", v))
    v = copy.deepcopy(wanted_hotkeys)
    v["AppleSymbolicHotKeys"]["60"]["enabled"] = 0
    bad_settings.append(("symbolic-hotkeys", v))
    v = copy.deepcopy(wanted_hotkeys)
    v["AppleSymbolicHotKeys"]["60"]["value"]["parameters"] = []
    bad_settings.append(("symbolic-hotkeys", v))
    for unit, v in bad_settings:
        refuses(lambda u=unit, value=v: c.validate_settings(u, value))

    # Strict original-byte JSON: escaped-equivalent duplicate keys, nested
    # duplicates, malformed/trailing bytes, UTF-8/surrogate/nonfinite refusals.
    malformed = [b'{"a":1,"\\u0061":2}', b'{"a":{"x":1,"x":2}}', b'{"a":1} trailing',
                 b'{"a":', b'{"a":"\xff"}', b'{"a":NaN}', b'{"a":"\\ud800"}']
    for raw in malformed:
        refuses(lambda r=raw: c.decode(r))
    assert c.decode(b'{"a":{"x":1},"b":{"x":2},"string":"x\\\"y,{}[]"}')["b"]["x"] == 2
    bad_envelopes = [dict(formatVersion=True, source="host", settings=desired),
                     dict(formatVersion=2, source="host", settings=desired),
                     dict(formatVersion=1, source="auto", settings=desired),
                     dict(formatVersion=1, source="host", settings=desired, extra=True)]
    for envelope in bad_envelopes:
        refuses(lambda v=envelope: c.document("karabiner", c.encoded(v)))

    # Every Nix document consumer validates the same shape and raw bytes as
    # the runtime tool, including dormant data and valid/refused empties.
    validation = DOMAIN / "modules/programs/desktop-tools/karabiner/_validation.nix"
    contract = c.CONCERN / "units.json"

    def nix(unit, raw):
        path = work / "nix-document.json"
        path.write_bytes(raw)
        expr = f'(import {validation} {{lib={{}};contract=builtins.fromJSON (builtins.readFile {contract});}}).document "{unit}" {path}'
        return subprocess.run(["nix", "eval", "--impure", "--json", "--expr", expr], capture_output=True)

    # Nix representability covers every managed value/key and dormant recovery
    # data; raw-reader runtime siblings above remain outside that boundary.
    boundary = {"min": -(1 << 63), "max": (1 << 63) - 1,
                "nested": [True, False, None, "", "한글", "\x01", {"newline": "\n"}],
                "floating": [0.25, 1.0, -1.8446744073709552e19, 1e20]}
    boundary_settings = copy.deepcopy(desired)
    boundary_settings["global"]["representation"] = boundary
    for doc in [{"formatVersion": 1, "source": "host", "settings": boundary_settings},
                {"formatVersion": 1, "source": "configs", "settings": {"recovery": boundary}},
                {"formatVersion": 1, "source": "host", "settings": c.project("karabiner", c.decode(host.read_bytes()))},
                {"formatVersion": 1, "source": "host", "settings": c.document("karabiner", first.read_bytes())["settings"]}]:
        raw = c.encoded(doc)
        result = nix("karabiner", raw)
        assert result.returncode == 0, result.stderr.decode()
        assert json.loads(result.stdout) == c.document("karabiner", raw)
    assert json.loads(nix("symbolic-hotkeys", second.read_bytes()).stdout) == c.document("symbolic-hotkeys", second.read_bytes())
    representation_bad = []
    known_name = copy.deepcopy(desired)
    known_name["profiles"][0]["name"] = "Main\x00"
    representation_bad.append({"formatVersion": 1, "source": "host", "settings": known_name})
    for bad in ["\x00", -(1 << 63) - 1, 1 << 63, {"escaped\x00key": True}, {"nested": [False, {"deep": "nul\x00"}]}]:
        managed = copy.deepcopy(desired)
        managed["global"]["unknownNested"] = bad
        representation_bad.append({"formatVersion": 1, "source": "host", "settings": managed})
        representation_bad.append({"formatVersion": 1, "source": "configs", "settings": {"recovery": [bad]}})
    for doc in representation_bad:
        raw = c.encoded(doc)
        assert c.decode(raw) == doc  # Valid raw JSON; refusal is at Nix consumption.
        refuses(lambda r=raw: c.document("karabiner", r))
        assert nix("karabiner", raw).returncode != 0
        if doc["source"] == "host":
            refuses(lambda value=doc["settings"]: c.validate_settings("karabiner", value))
    for unit, settings in [("karabiner", desired), ("karabiner", valid_empty), ("symbolic-hotkeys", valid_disable)]:
        doc = {"formatVersion": 1, "source": "host", "settings": settings}
        r = nix(unit, c.encoded(doc))
        assert r.returncode == 0, r.stderr.decode()
        assert json.loads(r.stdout) == c.document(unit, c.encoded(doc))
    dormant["source"] = "configs"
    assert nix("karabiner", c.encoded(dormant)).returncode == 0
    for unit, settings in bad_settings:
        assert nix(unit, c.encoded({"formatVersion": 1, "source": "host", "settings": settings})).returncode != 0
    for raw in malformed:
        assert nix("karabiner", raw).returncode != 0
    for envelope in bad_envelopes:
        assert nix("karabiner", c.encoded(envelope)).returncode != 0
    # Duplicate key scopes are independent and strings cannot spoof structural tokens.
    assert nix("karabiner", c.encoded({"formatVersion": 1, "source": "configs", "settings": {"a": {"x": 1}, "b": {"x": 2}, "s": "x\"y,{}[]"}})).returncode == 0

    # A permanent apply adapter consumes the same contract/projection and keeps
    # runtime siblings. Disabled/unselected units perform no reads or writes.
    settings_path = work / "adapter-settings.json"
    settings_path.write_bytes(c.encoded(desired))
    hotkeys_settings = work / "adapter-hotkeys.json"
    hotkeys_settings.write_bytes(c.encoded(valid_disable))
    args = argparse.Namespace(command="apply", unit=["karabiner", "symbolic-hotkeys"],
                              settings=[str(settings_path), str(hotkeys_settings)], host=str(host), hotkeys_host=str(hotkeys),
                              target=str(host), hotkeys_target=str(hotkeys))
    assert quiet(lambda: c.adapt(args))[0] == 0
    assert json.loads(host.read_bytes())["unmanaged"] == { "runtime": True, "nul": "x\x00", "integer": 1 << 63 }
    assert json.loads(hotkeys.read_bytes())["AppleSymbolicHotKeys"]["7"] == observed_hotkeys["AppleSymbolicHotKeys"]["7"]
    args.command = "check"
    assert quiet(lambda: c.adapt(args))[0] == 0
    # Arbitrary extension members can hold JSON booleans or numbers.
    # Python considers True and 1 equal, but these are distinct settings.
    example = json.loads(settings_path.read_bytes())
    example["profiles"][0]["extension_value"] = True
    settings_path.write_bytes(c.encoded(example))
    observed = json.loads(host.read_bytes())
    observed["profiles"][0]["extension_value"] = 1
    host.write_bytes(c.encoded(observed))
    assert quiet(lambda: c.adapt(args))[0] == 1
    args.command = "apply"
    assert quiet(lambda: c.adapt(args))[0] == 0
    assert json.loads(host.read_bytes())["profiles"][0]["extension_value"] is True
    args.unit = []
    args.settings = []
    args.host = str(work / "must-not-read")
    args.hotkeys_host = str(work / "must-not-read-either")
    assert c.adapt(args) == 0


if __name__ == "__main__":
    with tempfile.TemporaryDirectory(prefix="configs-darwin-capture-fixture-") as temporary:
        test(Path(temporary).resolve())
    print("✓ Karabiner observation, validation and apply fixtures")
