#!/usr/bin/env python3
"""Browse one host's configuration or compare the policies in two host flakes."""
import argparse
import json
import os
import subprocess
import sys


def evaluate(ref, output, projection=None):
    command = ["nix", "eval", "--json", "--no-write-lock-file"]
    override = os.environ.get("CONFIGS_PROVIDER_OVERRIDE")
    if override:
        command.extend(["--override-input", "configs", override])
    if projection:
        command.extend(["--apply", projection])
    command.extend(["--", f"{ref}#{output}"])
    return json.loads(subprocess.check_output(command))


def nix_string(value):
    # User-provided names remain data, including quotes and interpolation syntax.
    literal = json.dumps(json.dumps(value)).replace("${", "\\${")
    return f"(builtins.fromJSON {literal})"


def catalog(ref, host, item):
    choices = evaluate(ref, "lib.hostCatalogs", f"hosts: builtins.getAttr {nix_string(host)} hosts")
    if item:
        for kind in ("programs", "integrations", "groups", "channels"):
            if item in choices[kind]:
                entry = choices[kind][item]
                if kind == "groups":
                    entry = {**entry, "members": [name for name, program in choices["programs"].items()
                                                  if program["group"] == item]}
                yield kind, entry
        return
    groups = {}
    for name, program in choices["programs"].items():
        groups.setdefault(program["group"], []).append(name)
    yield "groups", groups
    yield "integrations", choices["integrations"]
    yield "channels", sorted(choices["channels"])


def explain(ref, host, item):
    # Resolve the effective settings and their sources in one flake snapshot.
    # Older pins can still explain selections from their settings report.
    snapshot = evaluate(ref, "lib", f"""
        api: let
          host = {nix_string(host)};
          item = {nix_string(item)};
          report = api.hostSettings.${{host}};
          sources = api.hostSelectionSources.${{host}} or null;
          group = report.programs.${{item}}.group or null;
        in {{
          inherit report;
          declarations = if sources == null || group == null then null else {{
            group = sources.groups.${{group}} or [];
            enable = sources.programs.${{item}}.enable or [];
            preferences = sources.programs.${{item}}.preferences or {{}};
          }};
        }}
    """)
    report = snapshot["report"]
    if item in report["programs"]:
        program = report["programs"][item]
        reasons = []
        if program["reason"] == "group":
            reasons.append(f"Group {program['group']} selects {item}.")
        elif program["reason"] == "program":
            reasons.append(f"The configuration explicitly selects {item}.")
        elif program["explicit"] is False:
            message = f"The configuration explicitly disables {item}"
            if program["groupSelected"]:
                message += f" even though group {program['group']} is selected"
            reasons.append(message + ".")
        elif not program["requested"]:
            if not program["groupSelected"] and program["explicit"] is None:
                reasons.append(f"Group {program['group']} is off and no individual selection requests {item}.")
            elif program["supported"] is False:
                reasons.append(f"The selected supplier for {item} does not support this platform.")
            elif program["available"] is False:
                reasons.append(f"{item} requires an environment class this host does not provide.")
        if program["requested"] and not program["selected"]:
            reasons.append(f"The evaluated {program['provider']} configuration leaves the catalog entry for {item} inactive.")
        required = {name: report["channelRequests"][name] for name in program["requiredBy"]}
        for channel, request in required.items():
            requesters = ", ".join(request["programs"])
            if requesters:
                reasons.append(f"{requesters} → channel {channel} → {item}")
            if request["explicit"]:
                reasons.append(f"Explicit channel {channel} → {item}")
        if reasons:
            yield "why", reasons
        if snapshot["declarations"] is not None:
            yield "declarations", snapshot["declarations"]
        yield "program", program
        if required:
            yield "requiredByChannels", required
    if item in report["nativePackages"]:
        yield "nativePackageDeclarations", report["nativePackages"][item]
    if item in report["integrations"]:
        integration = {"selected": True}
        if "environment" in report:
            integration["settings"] = report["environment"]["integrations"][item]
        yield "integration", integration


def policies(ref):
    reports = evaluate(ref, "lib.hostSettings")
    for report in reports.values():
        # Compare package supply, not Nix store paths identifying declaring modules.
        report["nativePackages"] = {
            name: sorted(
                ({k: v for k, v in package.items() if k != "declaration"} for package in packages),
                key=lambda package: json.dumps(package, sort_keys=True),
            )
            for name, packages in report["nativePackages"].items()
        }
    return reports


def differences(before, after):
    changes = {}
    for key in sorted(before.keys() | after.keys()):
        if key not in before:
            changes[key] = {"added": after[key]}
        elif key not in after:
            changes[key] = {"removed": before[key]}
        elif before[key] != after[key]:
            old, new = before[key], after[key]
            if isinstance(old, dict) and isinstance(new, dict):
                changes[key] = differences(old, new)
            else:
                changes[key] = {"before": old, "after": new}
    return changes


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--flake", default=".", help="consumer flake for catalog and explain (default: current directory)")
    commands = parser.add_subparsers(dest="command", required=True)
    browse = commands.add_parser("catalog")
    browse.add_argument("host")
    browse.add_argument("item", nargs="?")
    show = commands.add_parser("explain")
    show.add_argument("host")
    show.add_argument("item")
    compare = commands.add_parser("diff", help="compare evaluated selection, supply and file policies")
    compare.add_argument("before")
    compare.add_argument("after")
    args = parser.parse_args()
    if args.command == "diff":
        result = differences(policies(args.before), policies(args.after))
    else:
        query = catalog if args.command == "catalog" else explain
        result = dict(query(args.flake, args.host, args.item))
        if not result:
            parser.exit(1, f"No {args.command} entry for {args.item!r} on {args.host!r}.\n")
    print(json.dumps(result, ensure_ascii=False, indent=2, sort_keys=args.command != "explain"))


if __name__ == "__main__":
    try:
        main()
    except subprocess.CalledProcessError as error:
        sys.exit(error.returncode)
