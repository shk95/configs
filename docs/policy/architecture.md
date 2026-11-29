# Configuration domains

## Decision

This monorepo has three independent configuration domains: `unixlike`,
`windows`, and `common`.

The repository boundary provides search, provenance, and review history. It
does not require the domains to share an evaluator, module graph, release, or
deployment. Each deployable domain must be understandable and operable from
its native environment.

The previous model optimized for the smallest common implementation by making
the flake compose Windows output on a Unix-like host. That reduced duplicated
text but introduced synchronous coupling, foreign-platform validation gaps,
and a growing cross-platform option model. The new model optimizes for local
ownership and independent change instead.

## Default rule: keep implementations separate

Similarity is not sufficient evidence for a common abstraction. Begin with
separate Unix-like and Windows implementations, even when that duplicates
settings or code.

Agents and maintainers may inspect another domain and copy the useful parts.
The copy is an adoption event, not a permanent synchronization contract. Once
copied, the destination domain owns the result, validates it natively, and may
change it independently.

Do not add cross-domain generation merely to avoid duplication. Duplication is
cheaper than a shared authority when platform behavior, package versions,
paths, release cadence, or validation environments can diverge.

## Unix-like domain

The Unix-like domain covers Linux, WSL, NixOS, Home Manager, and macOS. Nix and
the flake are its composition authority.

### Unix-like module layout

It owns one tree, `unixlike/`, which holds:

- the flake and its lock;
- the standalone program API in `api/` and the host composition API in
  `host-api/`, which consumes the program supply and host preferences;
- individual program definitions under `modules/programs/`, each with its
  named preferences and any supplementary supply channels it provides;
- reusable platform settings and session integrations under `modules/environments/`;
- Unix-like payloads beside the definitions that deliver them;
- Unix-like evaluation, build and activation tooling under `tool/`.

[provider.nix](../../unixlike/provider.nix) discovers the two source trees
independently. It passes program definitions to `mkProgramCatalog` and merges
their native fragments with the environment modules. The provider publishes the
catalog, environment API and flake outputs. The program framework owns named
file placement, including backup and installation of editable files. Host
extensions add files and preferences by program ID. Each host selects values
against its extended catalog. Its package settings, inventory and
ownership checks are in `unixlike/provider/`. Development tools and flake
artifact checks live under `unixlike/tool/`.

The [environment entry point](../../unixlike/modules/environments/default.nix)
selects the home and system modules for each host. Under `environments/`,
`shared/` holds the common base, including the [typed account and Git identity](../../unixlike/modules/environments/shared/identity.nix).
`targets/` holds settings specific to an output type, and `contexts/` holds
conditions such as WSL and graphical mode that apply across output types.
The [state versions](../../unixlike/modules/environments/state-versions.nix)
are reviewed together and supplied to every host.

Each optional integration in `integrations/` contributes its own
`environmentIntegrations.<name>` with the supported targets, graphical requirement
when applicable, its settings schema and the native modules that realize those settings. For example, the
[Niri session](../../unixlike/modules/environments/integrations/niri-session/default.nix)
groups the selection with its desktop services, idle locking and input method.
The host API applies the preferences requested by each host.

`.envrc` and the `Justfile` are the exceptions and stay at the repository
root: direnv reads the first there, and where the second belongs is a separate
decision. The domain's documents are the third: they live in the Unix-like
scope directories under `docs/`, beside the other scopes' documents
(`docs/policy/decisions/repository/documents-classified-by-scope.md`,
`docs/policy/decisions/unixlike/unixlike-domain-owns-its-tree.md`,
`docs/policy/decisions/unixlike/concern-first-inside-the-domain.md`).

### Payloads and composition

A payload is not only a file a domain owns. It has a format, and being well
formed is a property of that format rather than of the domain holding it, so it
needs a parser that the domain's own evaluator does not provide. Nix delivers
payloads with `.source`, which copies without reading, so evaluation and build
evidence say nothing about payload content. Each deployable domain therefore
declares its payloads and their formats — `unixlike/payloads.json` for
Unix-like, the `Parser` field of `windows/desired/manifest.json` for Windows —
and validates them with the parser that will consume them. On the Unix-like
side the scanned tree is the module tree, and what separates a payload from a
module is that the evaluator reads Nix and copies everything else; a script a
module interpolates is copied the same way, so it is declared and parsed too.
The two declarations are independent copies of one idea, not a shared
authority, and neither imports the other. A payload the host application
rewrites in place cannot be delivered as a link into the store at all, so its
desired state declares the members it owns and one projection onto those
members decides drift, what is written and what may be captured, leaving
whatever the application keeps beside them as runtime
(`docs/policy/decisions/unixlike/karabiner-desired-state-by-projection.md`).

The consumer pins the Unix-like flake and passes its host directory to
`lib.mkHostFlake`. The [host API](../../unixlike/host-api/README.md) evaluates
each machine with the profiles it selects. Catalog and environment choices
belong in those profiles. Machine-specific native modules own accounts,
storage, access and device settings. Consumers own installation and activation.

The environment entry point applies the selected target and context. WSL is
a command-line context. Its host supplies any Windows-side terminal.
NixOS-WSL uses the provider's pinned module. Shared features contribute to
internal module classes. Directory walk order must not change an output.
[Unix-like invariants](invariants/unixlike/) describe the checks on these
boundaries.

### Tool supply and configuration

Each program has one installation owner on a host. Its configuration may be
managed separately. The catalog resolves a supplier for each selected
program and provisions the tools required by that supplier. An individual
program choice overrides its group. Profiles can add preferences and named
files across suppliers. The [program API](../../unixlike/api/README.md)
defines the extension points for programs and channels.

A provider check uses synthetic consumers and builds focused artifacts such
as generated settings and patches. A real host's build, runtime and activation
evidence belong to its consumer.

## Windows domain

The Windows domain covers native Windows packages, files, registry values,
application lifecycle, validation, backup, and reconciliation. Its target
authority is a Windows-owned source manifest and payload tree consumed directly
by PowerShell.

It must be possible to author, check, and Apply Windows desired state without
building a Nix output on Linux or macOS. Foreign-host syntax checks may be
useful supplementary evidence, but they cannot be the authority for Windows
runtime behavior.

Windows deployment consumes a Windows domain release tag. Native Pester and
read-only `bootstrap.ps1 -Check` evidence precede any explicit Apply.

The domain presents one entry point. Each of its verbs runs one of the
domain's own scripts and hands back that script's exit status unchanged, so
check evidence reaches an operator through the entry point exactly as it
does through the script; a command the entry point could not hand to its
script fails the run, and a verb it does not know is refused with a status
no check outcome uses, because the entry point names the scripts and decides
nothing they decide.

Two shells serve the domain: the one the host ships, which runs the entry
point and the bootstrap that installs the newer one, and PowerShell 7, which
is the management runtime after bootstrap. A script that can run before the
newer shell exists stays within the older one, because a host that needs
bootstrap is by definition a host without it. One narrow capability path also
uses the older shell after bootstrap: when the default PowerShell 7 Appx query
fails, detection starts one bounded, same-user Windows PowerShell 5.1 child
from the inbox system path. The package name crosses UTF-8 stdin as data and
only a validated name, presence and first-package version cross back; this
does not make the module or the other management scripts 5.1-compatible.

Windows Appx and terminal-delegation summaries preserve why their evidence is
unverified. An Appx or required support value that could not be read is an
unavailable observation; a typed terminal support result below its documented
condition is a known support limit. Both retain the existing unverified status
and exit ranking, while only the first is described as undecided. Normal output
and `REQUIRE_NATIVE` failure output use the same categorized reason list, so
changing presentation cannot drop or count one of those reasons twice.

The source manifest and every owned payload live below `windows/desired/`.
PowerShell reads that source directly; there is no Nix-rendered Windows
consumer tree.

The manifest declares features, and every package, managed file, font, and
registry delegation is owned by exactly one of them. A feature may declare
that it requires another when its payload cannot be honest without it, and
a host's selection is closed over those declarations and refuses a feature
the manifest does not declare rather than ignoring it. Which features
a host deploys is host state recorded in that host's `state.json`, not
desired state: the repository declares what exists and a host records how
much of it it took. A minimal deployment is therefore a supported outcome
rather than an incomplete one, and drift is only ever computed against the
selected set. Deselection stops management; it never uninstalls or deletes
what an earlier Apply deployed.

The manifest is held to a few more rules because a host reads it with no
evaluator in front of it. Every identifier is unique, so a plan and a state
record can name an item without ambiguity. A file that varies by Windows
build declares its variants as a strictly descending list ending in an
unconditional one, so every host resolves to exactly one payload and none
falls through. A managed file names a parser the domain actually has and
a comparison mode the domain declares, and a mode that reads both sides
in one format is refused on any other parser, because a check that cannot
parse what it compares reports nothing. An unsupported manifest or state
schema is refused before any comparison, so an older module never misreads
a newer shape as drift. A subset-compared file drifts only on a property
its payload declares; whatever else the host keeps in that file is runtime
and never drift. A subset payload declares a list only when it has content,
because an empty declared list would claim whatever the host holds there
and absorb host state silently. The desired-state hash covers the manifest,
the selected features, and every variant of a selected file, and nothing a
host did not select, so drift is never reported for a payload a host never
deploys. A font is in exactly one declared install state on any host, and
a state that could only be finished by overwriting a file or registration
this repository did not write is a conflict rather than a repair. Deployment
expands exactly one content placeholder and capture restores exactly that
one; any other host-specific spelling is refused rather than invented. The
managed profile is one marked block in a file other owners also write: writing
it preserves every foreign block and refuses unpaired markers. A read-only
check answers whether an Apply is needed: it returns 0 when converged, 2
when anything drifted, and the unverified status only when its sole open
question, or a prerequisite the host lacks, could not be decided there,
with native evidence able to turn that into a failure. A host observation is
evidence only for the Windows builds the documented support boundary covers:
an item the host accepts but does not honour below that boundary is reported
unverified against its documentary source, never verified, and the build the
observation came from is named beside it. Capturing a build-selected file must
also validate its modelled setting prerequisites before accepting even matching content and preserve the selected
source's network policy, because choosing a filename does not prove that a
host's content belongs in it; an unsupported or undetermined prerequisite
leaves both sources untouched. Finally, the Windows
checks and suite read only the Windows tree and need no Unix-like toolchain,
because this domain must be authorable and checkable on its own host. They
also drop any repository context their caller exported, so a suite run from
a hook acts only on the fixture repositories it creates.

## Common domain

The common domain is an explicit exception for material whose semantics are
demonstrably platform-neutral. It is not a home for convenient helpers, similar
files, or speculative reuse.

Common material must:

- live below an explicit `common/` boundary;
- state the contract it owns and the consumers it intends to support;
- avoid platform paths, package managers, shell executable names, host
  inventory, and deployment behavior;
- have checks that do not depend on one consumer silently supplying context;
- be versioned and released independently;
- have no direct host activation or Apply step.

Consumers adopt a common release explicitly and asynchronously. Prefer copying
the selected content into the consuming domain so that it becomes locally
owned. If direct consumption is ever justified, pin the consumed common
version and document why the resulting dependency is worth the coupling. A
change to common `HEAD` must never silently change Unix-like or Windows output.

Creating or expanding `common` requires evidence from existing independent
implementations. The burden is to prove stable shared semantics, not to prove
that two files contain similar lines.

Until a common component exists the repository carries no common
classification, dispatch unit, or gate job; the change that creates the
domain restores all three together with its contract and checks, so common
content cannot land unchecked. A removed scope keeps a classifier arm for the
paths it once owned until its historical deletions are no longer inside any
pull-request range; a path nothing classifies cannot be pushed, and that
includes its own removal.

## Change and dependency rules

```text
unixlike change ──> provider checks ──> unixlike release ──> private consumer adoption
private host change ──> host checks ──> host release ──> authorized activation

windows change  ──> Windows checks  ──> windows release  ──> Apply

common change   ──> common checks   ──> common release
                                             │
                              explicit later adoption
                                  ┌──────────┴──────────┐
                                  v                     v
                           unixlike change       windows change
```

- A domain change does not require an unrelated domain release.
- Cross-domain adoption is a separate commit or pull request from the source
  change.
- CI may report similarities or available adoptions, but drift between
  independently owned copies is not a failure.
- A direct dependency across domains is forbidden unless its contract,
  version, and failure boundary are explicit.
- Root-level tooling may dispatch domain checks, but must not turn unrelated
  domain success into a prerequisite for a local change.
- An executable a domain owns lives under that domain's tree; `.envrc` and
  the `Justfile` are the root exceptions the Unix-like decision keeps until
  the Justfile's place is decided
  (`docs/policy/decisions/unixlike/unixlike-domain-owns-its-tree.md`,
  `docs/policy/decisions/windows/windows-entry-point-in-domain.md`).

## Repository governance plane

Version-control policy, check dispatch, hooks, CI wiring, and reusable agent
workflows are repository governance rather than configuration desired state.
They use the `repository` change scope because assigning them to one platform
would make that platform authoritative for the others.

This scope is deliberately narrow:

- it creates no host configuration, package, payload, or deployment;
- it does not participate in `unixlike`, `windows`, or `common` release tags;
- it may classify and dispatch domain checks without owning their semantics;
- domain behavior discovered during governance work is changed separately in
  the owning domain.

Check dispatch uses three evidence states rather than two. A check reports
verified with exit status 0, failed with any other status, and unverified with
69 when the host cannot supply one of its prerequisites. A failure outranks an
unverified result. `REQUIRE_NATIVE=1` turns unverified into failure. CI requires
its selected checks and pre-push requires outbound source and secret checks.
Native domain prerequisites belong to candidate verification.
The governance plane owns this contract and the hooks that consume it. Each
domain owns the detection of its own prerequisites and reports through the
contract rather than deciding what a missing tool means.

Ownership and check selection answer different questions. Ownership determines
which domain may author a path and which policy-scan scope applies. Gates select
checks by change effect. Commit selects quick staged checks. Candidate
verification selects common source scans for document edits and release
declarations. It selects platform contracts and development-tool fixtures by
effect. Focused payload checks provide local feedback. CI selects the owning
platform's suite for application settings.
Changes to the CI definition exercise platform contracts and routing fixtures.
Git for Windows fixtures require native Git evidence;
the Windows CI runtime-controller fixtures require hosted evidence.
Global policy scans and incoming history
checks cover each candidate. Unknown inputs, failed selection and unsupported
native stack events fail the stable result.

A staged gate checks the content selected for the commit. Unstaged edits and
untracked replacements cannot supply or invalidate that evidence. Domain quick
checks run against an isolated materialization of the index, including their
staged implementations; the caller's files and index remain unchanged.

Documents are owned the way code is. Everything the repository writes about
itself lives under `docs/`: policy (the model, the definition of done, the
candidates, the decision records and the invariant registry) under
`docs/policy/`, the provisional registry, work documents, current state and
reference material beside it. Inside each area a scope directory, or a file
named for a scope, owns what it holds, so a domain's decision record,
invariant, status or evidence item is that domain's change and lands with the
work it records; anything else under `docs/` is repository's. No area keeps a
hand-written list of its own documents: the list is printed from their
headers, and a hand-kept one would make every new record a repository edit.
No domain suite reads a document, so documents select no check unit by that
ownership.

Work needing sustained planning is recorded in paired specs and reports;
small coherent changes may record evidence in commit bodies or concise results.
Issues and roadmap entries are optional. Evidence remains truthful and dated
criteria amendments remain visible. Cancelled policy need not keep its old
validators or all reports active. Source messages do not implicitly close
issues; issue management is explicit. Role assignment and orchestration are
optional and do not add project obligations.

Shared branch/workspace/merge/CI/remote values live in the validated
`tool/version-control/policy.json`; workflow-only wiring lives in CI YAML.
Each execution owner declares its mechanical values; agents use the relevant
tracked operation rather than maintaining private policy. Execution records
and local handoffs supply neither approval nor liveness or deletion authority.

Project operation is complete without installed role plugins. Reusable
orchestration is externally owned and optional; model-specific adapters add
no policy. Source separation and installation are separate decisions.
See docs/policy/decisions/repository/external-work-role-orchestration.md.

CI runs for master pushes, explicit candidate dispatches and optional topic PRs and exposes `Required checks`
as stable exact-source evidence. Direct master commits have no mandatory PR
or status admission. Protection prevents deletion and ordinary force pushes and applies to
administrators. The optional maintenance App alone may replace history after
a live human-approved exact-source dispatch; its key is not available to
ordinary tools. The executor leaves protection unchanged. The bounded patch writer consumes the successful
PR result before its own merge and publication. An approved force exception
combines classic safeguards with an exact-master non-fast-forward ruleset,
whose sole bypass actor is the isolated App; default force denial needs no
exception capability. Source acceptance, domain
publication and host deployment remain separate events.

### Desired-state hygiene

Committed desired state carries no secret, no undeclared user or host name, no
absolute home path, and no snapshot of runtime state. The registry entries
named below state it. The invariant is repository-wide because every
domain publishes its desired state from one history, and it belongs to the
`repository` governance scope because assigning it to one platform would make
that platform authoritative for the others. The repository maintainer owns the
decision.

The failure it prevents is not hypothetical. A host path that reaches history
stays there after the file is edited, the way a credential does, and it turns a
public description of intended state into a description of one machine. Two
absolute home paths reached `docs/reference/troubleshooting.md` and stayed for the
document's whole history, because the sentence had a policy owner and no
enforcement owner, which "Governance design" says must not happen.

The invariants are registered, one file each, as
`INV repository/hygiene-home-paths`, `INV repository/hygiene-declared-names`,
`INV repository/hygiene-runtime-state`, `INV repository/hygiene-machine-identity`,
`INV repository/hygiene-exclusion-symmetry`, and the manual
`INV repository/hygiene-prose-account-name`; secret detection stays with the
secret scan as `INV repository/no-secret-in-history`. Each entry carries its
own qualifications, so this section no longer restates them.

One half of the first invariant is decidable by no scanner: a bare account name
in free prose has no naming context to recognise it by. It remains a manual
invariant, its evidence is the reviewer's reading of prose in the diff as
required by `docs/policy/definition-of-done/`, and the repository maintainer is its
decision owner. Nothing in the enforcement plane covers it.

Governance itself has separate authority layers:

```text
decision and invariant -> human procedure -> agent orchestration
                                      \-> deterministic enforcement -> evidence
```

The left side is durable project judgement. The right side is replaceable
implementation. A procedure may select commands but cannot invent a new
obligation; an enforcement mechanism must trace back to an invariant; evidence
records an execution and never becomes desired-state authority. This separation
keeps context concise while retaining reproducible operations.

The hooks a clone runs are audited as a directory rather than a string, and
the outcomes the hooks produce are recorded outside the working tree so that
the local gate's yield can be measured.

Repository operations expose an operator entry point that names intentional
commands and forwards to their implementations. Hooks and CI depend on the
implementation contracts directly. Tests may execute an entry point to prove
the command a person receives. Domain host commands remain under their
own domain interfaces; repository governance does not become a host
deployment authority.

## Invariant registry

The third layer of this repository's specification — what must remain true
of committed desired state and tooling — is enumerated under
`docs/policy/invariants/<scope>/`, one entry per invariant, rather than written as prose
in this document or in `AGENTS.md`. The registry is the authority for which
invariants exist. This document remains the authority for why: every entry
cites a section of this file or of `AGENTS.md` as its rationale, and an
entry with no such section is refused.

An entry declares its enforcement as `schema` (an evaluator or loader refuses
the violation), `tool` (a script exits non-zero), `fixture` (a test holds
positive and negative cases), `manual` (a reviewer evidence item named in
`docs/policy/definition-of-done/`), or `pending` (an issue, until a check exists).
`schema` and `tool` require a `fixture` on the same entry, because an
enforcement with no fixture is a convention written as a control. `pending`
is a declared gap with an owner; it is reported, never passed off as
enforcement.

The canonical statement lives in the registry and the enforcement point
carries only the entry's id, as the literal `INV <scope>/<slug>`. This is a
deliberate departure from the rule "rule text lives where it is enforced":
enforcement here spans POSIX shell, PowerShell and Nix, and a loader's error
string in one of them cannot serve as the repository-wide sentence. The id
at the enforcement point is what lets `tool/version-control/invariants`
verify coverage in both directions.

The registry does not replace the decision record. An entry may point at a
decision record under `docs/policy/decisions/` with `decision:`; the pointer is
checked, so a record cited by an entry cannot be renamed silently.

The rule runs in both directions. A fixture unit — a top-level `Describe` in
a Pester file, a banner section in a shell suite — names the invariant it
proves, and a unit that names none is a deletion candidate rather than
coverage. The 2026-09-03 review of the suite measured why: over 157 CI runs
the suite caught one configuration defect, and no fixture had ever caught a
regression, because every fixture proved a tool once and nothing tied it to
a claim.

## Provisional registry

The invariant registry records what must remain true. Its sibling
`docs/provisional/<scope>/` records what must eventually become false: an
experiment, a workaround, or a patch carried until upstream ships a fix. The
registry is the authority for which temporary measures exist; this document
remains the authority for why the mechanism does. An entry names the
condition that ends the measure (`exit-when`), what to watch for it
(`watch`), and the date by which someone looks again (`review-by`), and
every disposable line in the tree carries the entry's id as the literal
`PROV <scope>/<slug>`. `tool/version-control/provisional` checks both
directions, so a registration with no measure and a measure with no
registration are both failures. `docs/provisional/README.md` is the format
contract.

Time is the axis the invariant registry does not have. A measure without a
date is temporary only in the sentence that introduced it, which is how
`unixlike/flake.nix` came to describe an experiment whose exit criteria existed
nowhere else. An entry's `review-by` is at most 180 days after the later of
`since` and its last `reviewed:` line, and an extension moves the date and
says why in the entry rather than in a conversation.

An entry leaves the registry in one of two ways, and only one of them
throws the code away. Retirement deletes the entry and its tagged lines
together, because a registration outliving its measure is the same drift in
the other direction. Promotion keeps the code and writes a decision record;
the entry and its tags still go. Either way the decision record is what
survives: the registry holds only measures that are still live, so the
reason a measure was accepted and the alternatives rejected with it belong
under `docs/policy/decisions/`, where adopted rationale remains and a later reader can
still find out why the tree looks as it does. Extension is the third
outcome and the only one that keeps the entry: it moves `review-by` and
records why in the entry itself.

The registry reports overdue reviews to the owning scope. Registration and
the matching source tags carry the veto because omitting either would make a
temporary measure hard to find. A review date passing calls for a maintenance
decision independently of the source change being verified.

## Version control and releases

The repository keeps master and optional topic branches so history remains
easy to inspect. Readiness and deployment are domain-scoped rather than repository-wide.

- `master` is the release and ordinary work branch; it is not proof that
  every domain at that commit was deployed.
- A top-level topic groups the logical commits for one outcome with a no-ff
  merge into master.
- `unixlike-vMAJOR.MINOR.PATCH` identifies a validated Unix-like release.
- `windows-vMAJOR.MINOR.PATCH` identifies a validated Windows release.
- `common-vMAJOR.MINOR.PATCH` identifies a validated common release.

A tag certifies only its named domain. Unrelated files present at the same Git
commit do not acquire that certification. Evidence is recorded and reported
per domain.

Release inputs live in each releasing domain's `release.json`: previous basis,
exact SemVer, summary, compatibility and migration text. Unix-like and Windows
start independently at 1.0.0; no common release is introduced. CI and approval
state stay in GitHub. The exact two 2026.08.31 tag objects remain historical
exceptions to new-master reachability after reconstruction.

Release tags are annotated and immutable. The version comes from the owning
domain's release declaration at the target commit. A release target must be
reachable from `master`, which permits an earlier accepted state. The annotation is the portable release
evidence record and distinguishes evaluation, build, and native-runtime checks.
Activation and Apply remain later deployment events and are never inferred
from the tag.

A Windows annotation states the three lanes once for each host the release
speaks for, in a block opened by `Host: <label>`. Unix-like provider and
`common` annotations state the lanes once at domain level: neither tag
certifies a private Unix-like host. Each value opens with `passed`,
`unavailable` or `not applicable`. A Windows label names a kind of host and
never a machine: a tag is immutable and public, and the hygiene scan never
reads one. The Windows annotation declares its own hosts, because a
repository tool must not evaluate a domain to learn them
(`docs/policy/decisions/repository/release-annotation-states-each-host.md`).

The annotated tag is the only release record; the repository creates no
GitHub Releases. A Release is a second surface for the same event, editable
and deletable without touching the tag, so two records could disagree and the
mutable one would be the more visible of the pair
(`docs/policy/decisions/repository/annotated-tag-is-the-release-record.md`).

Commit subjects on the integration branches are Conventional Commits, and a
`unixlike/flake.lock` refresh is its own commit: the first keeps history
readable by tools that group by type, the second keeps a change that moves
every Unix-like derivation hash separable from the source change beside it.
Only its fixed patch publication declaration may accompany an automatic refresh
(`INV repository/conventional-subject`, `INV repository/flake-lock-isolated`).

Branch grouping follows the intended outcome. Ownership applies to individual
source commits, so a feature and the repository entry point it needs can reach
master together. Domain release and deployment retain their own evidence and
timing. Primary and linked checkouts have the same authoring authority.
Operation follows the relevant procedure and task authorization.
The current contract is
`docs/policy/decisions/repository/master-topic-workflow.md`.

The automated Unix-like input patch retains its current-master, permitted-input,
published-baseline, exact-CI, credential and immutable-tag boundaries. It uses
a checked topic PR as its automation mechanism. Direct master changes may
race it; stale candidates stop without automatic source repair. Routine edits
never fetch, publish, integrate or prune implicitly. Dev promotion and separate
dev/master first-parent lanes are retired without rewriting past history.

## Why the repository remains a monorepo

Independent ownership does not require separate repositories. Keeping the
domains together preserves provenance and makes selective comparison and
copying inexpensive for people and agents. Repository separation is justified
only if access control, lifecycle, or release infrastructure later requires it.
