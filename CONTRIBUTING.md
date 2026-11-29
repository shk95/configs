# Contributing

This is the workflow for people and tools. `AGENTS.md` contains stable
judgement and safety rules, `docs/policy/architecture.md` defines domain ownership,
and `README.md` contains usage.

Repository text is English because the repository is public.

Read the [procedure index](docs/development/README.md) for one task concern.
The headings below preserve existing links; each procedure has one full text.

## Prepare a clone

See [Prepare a clone](docs/development/environment.md#prepare-a-clone).

## Classify the change

See [Classify the change](docs/development/authoring.md#classify-the-change).

## Branch and commit flow

See [Branch and commit flow](docs/development/authoring.md#branch-and-commit-flow).

## Local verification and integration

See [Local verification and integration](docs/development/verification.md#local-verification-and-integration).

## Local work and handoff

See [Local work and handoff](docs/development/handoff.md#local-work-and-handoff).

## Workspace preservation

See [Workspace preservation](docs/development/handoff.md#workspace-preservation).

## Candidate CI without a PR

See [Candidate CI without a PR](docs/development/publication.md#candidate-ci-without-a-pr).

## GitHub integration

See [GitHub integration](docs/development/publication.md#github-integration).

## Explicitly approved history maintenance

See [Explicitly approved history maintenance](docs/development/publication.md#explicitly-approved-history-maintenance).

## Add or change governance

See [Add or change governance](docs/development/governance.md#add-or-change-governance).

## Add or change an invariant

See [Add or change an invariant](docs/development/governance.md#add-or-change-an-invariant).

## Register a provisional measure

See [Register a provisional measure](docs/development/governance.md#register-a-provisional-measure).

## Retire, extend or promote a provisional measure

See [Retire, extend or promote a provisional measure](docs/development/governance.md#retire-extend-or-promote-a-provisional-measure).

## Plan and verify work

See [Plan and verify work](docs/development/handoff.md#plan-and-verify-work).

## Record a decision

See [Record a decision](docs/development/governance.md#record-a-decision).

## Observe before adding or removing

See [Observe before adding or removing](docs/development/governance.md#observe-before-adding-or-removing).

## Unix-like changes

1. Put individual program definitions in `unixlike/modules/programs/` and shared environment settings in `unixlike/modules/environments/`.
   For structure/composition, read [module layout](docs/policy/architecture.md#unix-like-module-layout).
2. Put Unix-like source payloads in their owning Unix-like asset location.
3. Register each program through the program API. Keep platform module selection
   in `unixlike/modules/environments/default.nix`. Add common settings under
   `shared/`, output-specific settings under `targets/`, and WSL or graphical settings
   under `contexts/`. Register environment integrations in `integrations/`. Keep named program preferences with the program.
4. Run narrow formatting, lint, program selection and native module checks.
   An independent consumer fixture verifies that a catalog can run with only
   the API and its own program file.
5. Extend the host composition interface in `unixlike/host-api/`. Keep real
   accounts, machine modules and host outputs in `configs-hosts`. Set provider state versions in `unixlike/modules/environments/state-versions.nix`.

### Validate a private Unix-like host

From the consumer checkout, evaluate or build the named [host output](unixlike/host-api/README.md#building-a-host). Its lock selects the provider. The consumer owns installation planning and disk-layout tests. Record host builds and native runtime checks separately.
Installation, activation, switch, reboot and rollback require an explicit
request for the selected host.

### Capture editable host settings

Select `programs.<id>.capture = true` and editable host-owned file sources in
the host manifest. From the active generation, run `configs-capture preview`
in the host checkout. Review its diff and pass the printed review ID to
`configs-capture save REVIEW_ID`. See the [editable settings API](unixlike/api/README.md#capture-editable-settings).
Use `just karabiner-check` to compare the public Karabiner examples.

## Windows changes

Windows declarations, payloads, checks, and Apply logic live inside `windows/`
and are validated on native Windows.

1. Edit `windows/desired/manifest.json` for features, packages, and
   managed-file policy. Every package, managed file, the font, and the terminal
   delegation names exactly one declared feature; a new payload without one is
   rejected when the manifest loads.
2. Edit owned payloads below `windows/desired/files/`.
3. Update PowerShell under `windows/src/` when reconciliation semantics change.
4. Run native Windows tests and read-only host verification.
5. Create a Windows release tag only after the required native evidence exists.

Prepare missing native tools explicitly with `windows/win-env.ps1 setup-dev`;
that operation installs development dependencies. Native read-only verification is:

```powershell
.\windows\win-env.ps1 validate
.\windows\win-env.ps1 test
.\windows\win-env.ps1 check
```

`win-env.ps1` is the domain's one entry point: each verb runs its target script
and returns that script's exit status unchanged, so
the evidence a verb produces is the script's; a command the script refuses
ends the run at 1. CI and the hooks use the same public verbs.

A branch that has not been pushed yet can still reach a native Windows
clone of this repository through the filesystem: in that clone, fetch the
branch from the Unix-like session's main checkout — never from a linked
worktree, whose `gitdir` file names a path Git for Windows cannot resolve —
check it out, run the commands above under that host's own `pwsh`, and
switch the clone back to its previous branch afterwards. Once the branch is
pushed, `origin` is the transport and no path across the boundary is needed.

`setup-dev.ps1` installs the contributor toolchain declared in
`windows/toolchain.json`, which is also what CI installs from, so local Windows
and CI use the same Pester discovery, scope, and assertion semantics and the
same Lua compiler. Without it the checks still run: a source whose parser is
absent is reported as unverified and the command exits 69, so Windows work
remains pushable from a clone that has not installed anything.

Apply is a deployment, not verification, and requires an explicit request:

```powershell
.\windows\win-env.ps1 apply
```

A host may deploy part of the manifest with `-Minimal`, `-Feature`, `-Add`, or
`-All`; `README.md` describes the selection model. Selection is host state and
is recorded in `state.json`, so a change to the feature model is a Windows
desired-state change while a host's chosen set is not. Report which selection
produced any `-Check` or Apply evidence, because a check that passed under a
minimal selection says nothing about the features it excluded.

A change made in an application's UI can be previewed through
`windows/win-env.ps1 capture -SourceRoot <provider-checkout> -Environment <environment-file> -Unit <id>`.
First capture requires `-Document <relative-file>`; later capture uses its
existing connection. SourceRoot is a clean provider checkout, while Environment
is the host declaration path. Adding `-Save` explicitly writes complete host-owned
originals. Regenerate the selected environment before Check or Apply.
See `windows/examples/README.md` for the declaration format and examples.
Capture does not modify provider source or perform Git publication. Publish
provider source edits through ordinary master commits or checked topic integration.

The native Windows suite exercises host-original generation and capture in
disposable fixtures. Foreign-host PowerShell results are fixture evidence;
hosted native Windows checks remain the management-runtime gate.

## Common changes

Do not create common material by default. First show that independently owned
Unix-like and Windows implementations have stable, genuinely platform-neutral
semantics.

When common ownership is justified:

Until the domain exists, no path under `common/` classifies; the change that
creates it restores classification, dispatch and the gate job first, or the
first commit is refused as having no owning scope.

1. Put it under `common/`, not under either platform domain.
2. Document its contract, supported consumers, and exclusions.
3. Give it consumer-independent checks.
4. Release it with a `common-v...` tag. It deploys nowhere.
5. Adopt it later through a separate Unix-like or Windows change.

Copying is the default adoption mechanism. Record provenance when useful, but
the destination owns the copy and does not owe future byte equality. A direct
import requires a pinned common version and an explicit decision explaining
why the coupling is acceptable.

## Verify

See [Verify](docs/development/verification.md#verify).

## Bounded scheduled release

See [Bounded scheduled release](docs/development/publication.md#bounded-scheduled-release).

### Input patch operation

See [Input patch operation](docs/development/publication.md#input-patch-operation).

### Manual operation and recovery

See [Manual operation and recovery](docs/development/publication.md#manual-operation-and-recovery).
