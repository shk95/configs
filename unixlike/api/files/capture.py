"""Review changes to the active generation's editable settings from the host checkout."""
import argparse
import difflib
import fcntl
import hashlib
import json
import os
from pathlib import Path
import secrets
import stat
import subprocess
import sys
import tempfile
from contextlib import ExitStack


class Refused(ValueError):
    pass


class Unavailable(Exception):
    pass


def run(argv, **kwargs):
    try:
        return subprocess.run(argv, stdout=subprocess.PIPE, check=True, **kwargs).stdout
    except subprocess.CalledProcessError as error:
        if error.returncode == 69:
            raise Unavailable("setting reader unavailable") from error
        raise


def text(raw):
    if b"\0" in raw:
        raise Refused("binary setting")
    return raw.decode("utf-8")


def merge(base, host, live):
    if live == base or host == live:
        return host
    if host == base:
        return live
    with tempfile.TemporaryDirectory() as work:
        paths = [Path(work, name) for name in ("checkout", "deployed", "live")]
        for path, data in zip(paths, (host, base, live)):
            path.write_bytes(data)
        result = subprocess.run(["git", "merge-file", "-p", *paths], stdout=subprocess.PIPE)
        if result.returncode:
            raise Refused("overlapping checkout and live edits; reconcile these changes before saving\n"
                          + text(result.stdout))
        return result.stdout


def merge_projection(command, baseline, source):
    def fields(operation, raw):
        values = json.loads(run([*command, operation], input=raw))
        if not isinstance(values, dict):
            raise Refused("adapter must return a JSON object of managed fields")
        # Serialized values distinguish JSON booleans from numbers.
        return {key: json.dumps(value, sort_keys=True, allow_nan=False)
                for key, value in values.items()}

    base = fields("decode", baseline)
    host = fields("decode", source)
    live = fields("observe", baseline)
    merged = dict(host)
    for key in sorted(base.keys() | live.keys()):
        old, new = base.get(key), live.get(key)
        if new == old or host.get(key) == new:
            continue
        if host.get(key) != old:
            raise Refused(f"overlapping edits to managed field {key}")
        if new is None:
            merged.pop(key, None)
        else:
            merged[key] = new
    result = source
    if merged != host:
        values = {key: json.loads(value) for key, value in merged.items()}
        result = run([*command, "encode"], input=json.dumps(values, allow_nan=False).encode())
        if fields("decode", result) != merged:
            raise Refused("adapter could not represent the merged fields")
    return json.dumps(live, sort_keys=True).encode(), result


def read_source(parent, name):
    fd = os.open(name, os.O_RDONLY | os.O_NONBLOCK | os.O_NOFOLLOW, dir_fd=parent)
    with os.fdopen(fd, "rb") as stream:
        info = os.fstat(fd)
        if not stat.S_ISREG(info.st_mode) or info.st_nlink != 1:
            raise Refused("host source must be a regular file with one link")
        return stream.read(), stat.S_IMODE(info.st_mode)


def replace(parent, name, expected, data):
    temp = ".configs-capture-" + secrets.token_hex(12)
    fd = os.open(temp, os.O_CREAT | os.O_EXCL | os.O_WRONLY, 0o600, dir_fd=parent)
    try:
        with os.fdopen(fd, "wb") as target:
            target.write(data)
            os.fchmod(fd, expected[1])
            target.flush()
            os.fsync(fd)
        if read_source(parent, name) != expected:
            raise Refused("host source changed during save")
        os.replace(temp, name, src_dir_fd=parent, dst_dir_fd=parent)
    finally:
        try:
            os.unlink(temp, dir_fd=parent)
        except FileNotFoundError:
            pass


def capture(entries, root, review, manifest):
    digest = hashlib.sha256()
    def bind(data):
        digest.update(len(data).to_bytes(8, "big"))
        digest.update(data)
    bind(os.fsencode(root))
    bind(manifest)
    changes = []
    with ExitStack() as opened:
        def directory(path, parent=None):
            fd = os.open(path, os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW, dir_fd=parent)
            opened.callback(os.close, fd)
            return fd
        checkout = directory(root)
        fcntl.flock(checkout, fcntl.LOCK_EX)
        for entry in entries:
            relative = Path(entry["destination"])
            if relative.is_absolute() or ".." in relative.parts or ".git" in relative.parts:
                raise Refused(f"invalid host path {relative}")
            parent = checkout
            for part in relative.parts[:-1]:
                parent = directory(part, parent)
            before = read_source(parent, relative.name)
            raw = before[0]
            base = Path(entry["baseline"]).read_bytes()
            try:
                if "adapter" in entry:
                    live, merged = merge_projection(entry["adapter"], base, raw)
                else:
                    target = Path(entry["live"])
                    if target.is_symlink() or not target.is_file() or target.samefile(root / relative):
                        raise Refused("expected a separate editable regular file")
                    live = target.read_bytes()
                    for data in (base, live, raw):
                        text(data)
                    merged = merge(base, raw, live)
            except Unavailable as error:
                raise Unavailable(f"{relative}: {error}") from error
            except (ValueError, OSError, subprocess.CalledProcessError) as error:
                raise Refused(f"{entry['id']}.{entry['name']} ({relative}): {error}") from error
            bind(raw)
            bind(live)
            bind(merged)
            bind(str(before[1]).encode())
            if merged != raw:
                changes.append((parent, relative, before, merged))
                if review is None:
                    for line in difflib.unified_diff(text(raw).splitlines(keepends=True),
                                                     text(merged).splitlines(keepends=True),
                                                     str(relative), str(relative) + " (capture)"):
                        if line.endswith("\n"):
                            sys.stdout.write(line)
                        else:
                            print(line)
                            print(r"\ No newline at end of file")
        token = digest.hexdigest()
        if review is not None and review != token:
            raise Refused("preview is stale or belongs to another checkout or generation")
        if not changes:
            print("No changes to capture.")
        elif review is None:
            print(f"To save these {len(changes)} file(s): configs-capture save {token}")
        else:
            for parent, relative, before, data in changes:
                replace(parent, relative.name, before, data)
                print(f"Saved {relative}", flush=True)


def main():
    parser = argparse.ArgumentParser(prog="configs-capture", description=__doc__)
    parser.add_argument("manifest", type=Path, help=argparse.SUPPRESS)
    commands = parser.add_subparsers(dest="command", required=True)
    commands.add_parser("preview")
    commands.add_parser("save").add_argument("review")
    args = parser.parse_args()
    raw = args.manifest.read_bytes()
    here = Path.cwd().resolve()
    for root in (here, *here.parents):
        if (root / "flake.nix").is_file():
            capture(json.loads(raw), root, getattr(args, "review", None), raw)
            return
    raise Refused("run capture inside the host flake checkout")


if __name__ == "__main__":
    try:
        main()
    except Unavailable as error:
        print(f"capture: {error}", file=sys.stderr)
        sys.exit(69)
    except (ValueError, OSError, subprocess.CalledProcessError) as error:
        sys.exit(f"capture: {error}")
