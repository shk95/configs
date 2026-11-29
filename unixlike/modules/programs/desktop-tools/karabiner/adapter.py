#!/usr/bin/env python3
"""Home Manager's finite-contract check/apply adapter; capture stays preview/save.

INV unixlike/host-written-payload-projected
"""
import argparse
import sys

from engine import CONTRACT, Refusal, Unavailable, adapt, decode, defaults, document, encoded, project, read_reader, reader_for, validate_settings


def parts(unit, settings):
    if unit == "symbolic-hotkeys":
        return settings[CONTRACT["units"][unit]["parent"]]
    return settings


def projection(args):
    unit = args.projection
    raw = sys.stdin.buffer.read()
    if args.command == "encode":
        fields = decode(raw)
        if set(fields) == {"configs"}:
            doc = {"formatVersion": 1, "source": "configs", "settings": fields["configs"]}
        else:
            settings = {CONTRACT["units"][unit]["parent"]: fields} if unit == "symbolic-hotkeys" else fields
            doc = {"formatVersion": 1, "source": "host", "settings": validate_settings(unit, settings)}
        return document(unit, encoded(doc))

    doc = document(unit, raw)
    host_owned = doc["source"] == "host"
    if args.command == "observe":
        live = project(unit, read_reader(reader_for(unit, args)))
        effective = doc["settings"] if host_owned else defaults(unit)
        if encoded(live) != encoded(effective):
            return parts(unit, live)
    return parts(unit, doc["settings"]) if host_owned else {"configs": doc["settings"]}


def main():
    p = argparse.ArgumentParser(description="Check/apply enabled module settings units")
    p.add_argument("command", choices=["check", "apply", "observe", "decode", "encode"])
    p.add_argument("--projection", choices=list(CONTRACT["units"]))
    p.add_argument("--unit", action="append", choices=list(CONTRACT["units"]), default=[])
    p.add_argument("--settings", action="append", default=[])
    p.add_argument("--host")
    p.add_argument("--hotkeys-host")
    p.add_argument("--target")
    p.add_argument("--hotkeys-target")
    args = p.parse_args()
    try:
        if args.command in ("observe", "decode", "encode"):
            if not args.projection:
                p.error("a projection requires its unit")
            sys.stdout.buffer.write(encoded(projection(args)))
            return 0
        return adapt(args)
    except Unavailable as error:
        print("unavailable: " + str(error), file=sys.stderr)
        return 69
    except (Refusal, OSError, KeyError, TypeError) as error:
        print("refused: " + str(error), file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
