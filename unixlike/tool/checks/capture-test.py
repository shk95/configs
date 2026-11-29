"""Exercise the generation-specific capture command in a disposable host checkout."""
import json
from pathlib import Path
import subprocess
import sys
import tempfile

DOMAIN = Path(__file__).resolve().parents[2]
KARABINER = DOMAIN / "modules/programs/desktop-tools/karabiner"


def run(args, **kwargs):
    return subprocess.run(args, check=True, text=True, stdout=subprocess.PIPE, **kwargs).stdout.strip()


def test(work):
    repo = work / "checkout"
    repo.mkdir()
    run(["git", "init", "-q", repo])
    folder = repo / "hosts" / "sample"
    folder.mkdir(parents=True)
    live = work / "home"
    live.mkdir()
    system = run(["nix", "eval", "--impure", "--raw", "--expr", "builtins.currentSystem"])
    mac = system.endswith("-darwin")
    (repo / "flake.nix").write_text('''
      { inputs.configs.url = "path:%s"; outputs = inputs: inputs.configs.lib.mkHostFlake {
          inherit inputs; hostDirectory = ./hosts;
      }; }
    ''' % DOMAIN)
    (folder / "host.nix").write_text('''
      { platform = "%s"; system = "%s"; user = "example"; homeDirectory = %s;
        git = { name = "Example"; email = "example@example.invalid"; };
        profiles = [./capture-profile.nix];
      }
    ''' % ("darwin" if mac else "home", system, "null" if mac else json.dumps(str(live))))
    (folder / "capture-profile.nix").write_text('''
      {
        programs.zellij = { enable = true; capture = true; files.config = {mode = "editable"; source = ./source.kdl;}; };
        programExtensions.zellij.files.linked = { target.home = ".linked"; source = ./other; };
        programs.zsh.enable = true;
        programs.zsh.files.local = {mode = "editable"; source = ./other;};
      }
    ''')
    if mac:
        (folder / "system.nix").write_text('''
          { system.primaryUser = "example"; users.users.example.home = "%s"; }
        ''' % live)
    base = "a\n2\n3\n4\nz\n"
    source = folder / "source.kdl"
    source.write_text(base)
    other = folder / "other"
    other.write_text("uncaptured")
    run(["git", "add", "."], cwd=repo)
    attr = ("darwinConfigurations.sample.config.home-manager.users.example"
            if mac else "homeConfigurations.sample.config")
    get = ["nix", "eval", "--raw", "--no-write-lock-file", f"path:.#{attr}.home.packages", "--apply",
           'ps: (builtins.head (builtins.filter (p: p.name == "configs-capture") ps)).drvPath']
    drv = run(get, cwd=repo)
    package = run(["nix", "build", "--no-link", "--print-out-paths", drv + "^*"])
    cli = Path(package) / "bin/configs-capture"
    target = live / ".config/zellij/config.kdl"
    target.parent.mkdir(parents=True)
    target.write_text(base.replace("a", "live"))
    source.write_text(base.replace("z", "host"))
    def preview():
        return run([cli, "preview"], cwd=repo)
    def refused(*args):
        result = subprocess.run([cli, *args], cwd=repo, capture_output=True)
        assert result.returncode != 0, args
        return result.stderr.decode()
    review = preview()
    assert "+live" in review and "other" not in review
    token = review.split()[-1]
    target.write_text(base.replace("a", "new"))
    assert "stale" in refused("save", token) and source.read_text().startswith("a")
    token = preview().split()[-1]
    run([cli, "save", token], cwd=repo)
    assert source.read_text() == "new\n2\n3\n4\nhost\n" and other.read_text() == "uncaptured"
    assert "No changes" in preview()
    source.write_text(base.replace("a", "conflict"))
    assert "overlapping" in refused("preview") and source.read_text().startswith("conflict")
    hostfile = folder / "capture-profile.nix"
    no_capture = hostfile.read_text().replace("capture = true", "capture = false")
    hostfile.write_text(no_capture)
    count = run([*get[:-1], 'ps: toString (builtins.length (builtins.filter (p: p.name == "configs-capture") ps))'], cwd=repo)
    assert count == "0"
    source.unlink()
    source.symlink_to(other)
    refused("save", token)
    assert other.read_text() == "uncaptured"

    # Same framework entry point with real Karabiner observation and disposable readers.
    source.unlink()
    example = json.loads((KARABINER / "karabiner.json").read_bytes())
    document = {"source": "host", "formatVersion": 1, "settings": example}
    source.write_text(json.dumps(document))
    baseline = work / "base.json"
    baseline.write_bytes(source.read_bytes())
    example["profiles"][0]["name"] = "live"
    target.write_text(json.dumps({**example, "runtime": 123}))
    manifest = work / "manifest"
    manifest.write_text(json.dumps([dict(id="karabiner-elements", name="karabiner",
        destination=str(source.relative_to(repo)), baseline=str(baseline),
        adapter=[sys.executable, "-B", str(KARABINER / "adapter.py"), "--projection", "karabiner", "--host", str(target)])]))
    command = [sys.executable, str(DOMAIN / "api/files/capture.py"), manifest]
    checkout = json.loads(baseline.read_bytes())
    checkout["settings"]["global"]["check_for_updates"] = True
    source.write_text(json.dumps(checkout))
    token = run([*command, "preview"], cwd=repo).split()[-1]
    run([*command, "save", token], cwd=repo)
    document["settings"]["global"]["check_for_updates"] = True
    assert json.loads(source.read_bytes()) == document
    assert "No changes" in run([*command, "preview"], cwd=repo)
    checkout["settings"]["profiles"][0]["name"] = "conflict"
    source.write_text(json.dumps(checkout))
    refusal = subprocess.run([*command, "preview"], cwd=repo, capture_output=True)
    assert refusal.returncode and b"overlapping edits to managed field profiles" in refusal.stderr
    assert json.loads(source.read_bytes()) == checkout
    target.unlink()
    missing = subprocess.run([*command, "preview"], cwd=repo, capture_output=True)
    assert missing.returncode == 69 and json.loads(source.read_bytes()) == checkout


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as temporary:
        test(Path(temporary).resolve())
    print("✓ host capture selection, three-way merge, stale review, conflict, alias refusal and program adapter")
