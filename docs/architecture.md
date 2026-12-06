# Architecture

`metacello-pin` reads Metacello baselines, finds every `spec repository: '...'` in them,
and asks GitHub for the commit SHA behind each GitHub reference. `pin` writes those SHAs
into the baseline. `lock` also follows the dependencies of the dependencies and writes a
Metacello script, the lock script, that tells Metacello to load each of them at that SHA.
`outdated` lists newer tags or commits for references that are already pinned, and
`update` rewrites them to a newer one. The CLI, the GUI and Playground code all use the
same core classes.

In a reference such as `github://owner/project:ref/path`, the ref is a branch, a tag or a
commit SHA. A reference is pinned when its ref is a full 40-character commit SHA. A
baseline can be read from files on disk, in Tonel format (one `.class.st` file per class)
or FileTree format (one file per method), or from a class loaded in the image.

## Overview

```mermaid
flowchart LR
    IN["Your baseline<br/>Tonel or FileTree files,<br/>or classes in the image"]
    MP["metacello-pin<br/>check · pin · lock · outdated · update"]
    GH[("GitHub<br/>commit SHAs, tags,<br/>dependencies' baselines")]
    O1["A report<br/>nothing is changed"]
    O2["Your baseline with SHAs<br/>commit it with Iceberg or git"]
    O3["Lock script<br/>metacello.lock.st"]

    IN --> MP
    GH -.-> MP
    MP -->|check, outdated| O1
    MP -->|pin, update| O2
    MP -->|lock| O3
```

`metacello-pin` reads your baseline, asks GitHub what each reference points to, and
produces one of three things: a report (`check`, `outdated`), the same baseline with SHAs
in place of branches and tags (`pin`, `update`), or a lock script for the whole dependency
tree (`lock`). It never runs code it downloads.

Inside, every command goes through the same chain of classes:

```mermaid
flowchart TB
    FE["CLI · GUI · Playground"]
    P["MPinProject<br/>MPinDirectoryProject (files) or MPinImageProject (classes)"]
    S["MPinScanner<br/>finds each spec repository: and answers MPinOccurrences"]
    W["MPinPinner (pin) · MPinUpdateFinder, MPinUpdater (outdated, update) · MPinLocker (lock)"]
    R["MPinGitHubResolver<br/>the only class that talks to the network"]
    GH[("GitHub")]

    FE --> P --> S --> W --> R --> GH
```

The CLI reads files, the GUI reads classes in the image, and a Playground can use either.
Both kinds of source are `MPinProject`s, so the rest of the chain is shared. `check` stops after the scanner. `pin` and
`update` write back through the project (files on disk, or recompiled classes to commit
with Iceberg), and `lock` writes a script instead.

## Packages

| Package | Role |
|---------|------|
| `MetacelloPin-Core` | The data classes, the scanner, the pinner, the locker, the GitHub resolver and the safe Tonel parser |
| `MetacelloPin-CLI` | `MPinCommand`, which runs the commands, and `MPinCommandLineHandler`, the command line entry point on Pharo 12 and 13 |
| `MetacelloPin-Clap` | `MPinClapCommand`, the command line entry point on Pharo 14 and 15, loaded only `for: #(#'pharo14.x' #'pharo15.x')` (add new Pharo versions there) |
| `MetacelloPin-GUI` | `MPinPresenter`, a window built with Spec2, Pharo's UI framework |
| `MetacelloPin-Tests` | SUnit tests, with `MPinStubResolver` answering instead of GitHub |
| `BaselineOfMetacelloPin` | The groups `Core` (core and CLI), `GUI`, `Tests` and `default` (everything) |

The core needs nothing beyond a standard Pharo 12, 13, 14 or 15 image: RBParser
for Smalltalk code, TonelParser and STON for Tonel files and JSON, and Zinc for HTTP. The tests pass on Pharo 12.0, 13.1, 14.0 and 15.0.

## Classes

### Data

| Class | What it holds |
|-------|---------------|
| `MPinReference` | One repository description, such as `github://owner/project:ref/path`, split into its parts |
| `MPinOccurrence` | One `spec repository: '...'` found in a baseline, plus what `pin`, `outdated` and `update` learn about it |
| `MPinVersion` | A version read from a tag name, such as `v1.2.3` |
| `MPinUpdate` | One version a pin can move to: the ref (`label`), its SHA and its `kind` |
| `MPinLockEntry` | One locked baseline: its name, reference, SHA, original ref and the baseline that required it |
| `MPinLockfile` | The result of `lock`: the entries in load order (dependencies first) and the warnings |

`MPinReference` knows whether the ref is a full 40-character SHA (`isPinned`) and whether
every part uses only allowed characters (`isWellFormed`). It answers a copy with the SHA as
the ref (`pinnedTo: sha`) and the path of `BaselineOf<Name>.class.st` in the repository.

`MPinOccurrence` records its method (`location`), the project name and kind
(`#baseline`, `#project` or `#package`), the position of the string in the method, and the
comment right after the string (`refComment`). When that comment is a ref name, such as
`"master"`, `originalRef` answers it. Pinning adds the SHA and the original ref (`resolvedSha`, `refLabel`) or the error
(`errorMessage`); `outdated` adds the versions it can move to (`updates`), and `update` the
one it moved to (`appliedUpdate`). The occurrence decides whether it can be pinned
(`isPinnable`, `unsupportedReason`) or updated (`canBeUpdated`) and builds the new string
(`pinnedLiteral`, `updatedLiteral:`).

`MPinVersion` accepts one to four numbers with an optional leading `v` and compares them
numerically, so `v1.10.0` is newer than `v1.9.0`. Tags such as `v1.0.0-rc1` are not
versions.

The `kind` of an `MPinUpdate` is `#tag` (a newer tag), `#branch` (the pinned branch has new
commits) or `#movedTag` (the pinned tag now points to another commit).

`MPinLockEntry` prints its `Metacello new ...; lock.` and `...; load.` statements
(`print:on:`). `MPinLockfile>>script` answers the text of the lock script, and `writeTo:`,
which both the CLI and the GUI use, writes it to a temporary file and then moves that file
over the target.

### Processing

| Class | What it does |
|-------|--------------|
| `MPinScanner` | Finds the `repository:` sends in a method source, a Tonel file, a FileTree method file or a class in the image |
| `MPinPinner` | Replaces each string that needs a pin with the SHA from the resolver |
| `MPinLocker` | Walks the dependency tree breadth-first and builds an `MPinLockfile` (see [lock](#lock)) |
| `MPinUpdateFinder` | Sets the versions each pinned GitHub baseline can move to on its occurrence (see [outdated and update](#outdated-and-update)) |
| `MPinUpdater` | Rewrites pins to newer versions |
| `MPinResolver` | The abstract class for resolvers |
| `MPinGitHubResolver` | Gets SHAs, tags and default branches from the GitHub REST API, and remote baseline sources from `raw.githubusercontent.com` |
| `MPinSafeTonelParser` / `MPinSafeSTONReader` | Parse Tonel files but refuse to create classes named in the file's metadata |

`MPinScanner` parses each method with `RBParser`. For each `repository:` send, an
enclosing `spec baseline: 'Name' with: [...]` or `spec package: 'Name' with: [...]` gives
the name and kind, and every enclosing `spec for: ... do: [...]` gives a platform name such
as `#pharo` or `#'pharo13.x'` (`platforms`, innermost first).

`MPinPinner` works from the end of the method to the start, so the recorded positions of
the earlier strings stay valid. `MPinUpdater` also implements `pinSource:occurrences:`,
so a project can rewrite its methods with either one.

`MPinResolver>>resolve:` rejects any answer that is not a SHA, and `tagsOf:` drops every
tag whose name or SHA is not safe. Subclasses implement `resolveSha:`, `listTags:`,
`defaultBranchOf:`, `fetch:path:at:` and `listFiles:path:at:`. `MPinGitHubResolver` reads API answers
with `MPinSafeSTONReader` and sends `GITHUB_TOKEN` to the API when the variable is set.

### Sources of baselines

`MPinProject` has two subclasses that answer the same messages: `occurrences`,
`pinWith: aResolver`, `lockWith: aResolver`, `outdatedWith: aResolver` and
`updateWith: anUpdater`. `pinWith:` and `updateWith:` both go through `rewriteWith:`, the
only rewriting method the subclasses implement.

For Playground code, `MPinProject` also has shortcuts named after the CLI commands:
`check`, `pinAll`, `outdated`, `update`, `updatePackage:`, `updatePackage:to:` and `lock`.
They use `MPinGitHubResolver` unless `resolver:` set another one, and answer an
`MPinReport`, which prints each reference and its note the way the CLI does. The CLI's
`report:` prints through `MPinReport` too, so the two outputs can't drift apart.

| Class | Reads | `pin` and `update` write |
|-------|-------|--------------|
| `MPinDirectoryProject` | Every `BaselineOf*.class.st` file (Tonel) and every instance method file in a `BaselineOf*.class` directory (FileTree) below a directory | The changed methods in the file (in FileTree, the source after the protocol line), through a temporary file moved over the original |
| `MPinImageProject` | The methods of one `BaselineOf` subclass in the image | Each changed method, recompiled in its protocol (commit the change with Iceberg) |

## Flows

### check

```
MPinDirectoryProject occurrences
  ├─ for each BaselineOf*.class.st: MPinScanner scanTonelString:
  │    └─ for each method: RBParser → repository: sends → MPinOccurrence
  └─ for each BaselineOf*.class/instance/*.st: MPinScanner scanFileTreeMethod:owner:
       └─ the source after the protocol line: RBParser → repository: sends → MPinOccurrence
```

`check` works offline. The CLI prints one line per occurrence and exits with status 1 if
any of them needs a pin.

### pin

```mermaid
sequenceDiagram
    participant P as MPinDirectoryProject
    participant S as MPinScanner
    participant N as MPinPinner
    participant R as MPinGitHubResolver
    P->>S: tonelMethodsIn: file contents
    loop each method
        P->>S: scanMethodSource:
        S-->>P: occurrences (with literal positions)
        P->>N: pinSource:occurrences:
        loop occurrences needing a pin, last first
            N->>R: refLabelFor: / resolve:
            R-->>N: "master" / 11e274dd…
            N->>N: replace literal at its position
        end
        P->>P: replace the method body in the file (only if it appears once)
    end
    P->>P: write temp file, move over the original
```

Only the string changes; the rest of the method, formatting included, stays as it was:

```smalltalk
with: [ spec repository: 'github://svenvc/NeoJSON:11e274dd96dc9636cab90929937b7cd09719de7c/repository' "master" ].
```

Running `pin` again changes nothing, because it skips references that are already SHAs.

### outdated and update

```mermaid
sequenceDiagram
    participant U as MPinUpdater
    participant F as MPinUpdateFinder
    participant R as MPinGitHubResolver
    U->>F: check: occurrence
    alt the ref comment is a version, such as "v0.1.3"
        F->>R: tagsOf:
        R-->>F: v0.1.5 -> ee7e23c…, v0.1.4 -> 9e4910f…, …
        F->>F: keep the tags with a higher version, newest first
    else the ref comment is a branch, such as "master"
        F->>R: resolve: (reference withRef: 'master')
        R-->>F: 11e274dd…
        F->>F: an update only if the SHA differs from the pin
    end
    F-->>U: occurrence updates
    U->>U: choose one, replace the string and the comment
```

`outdated` stops after the finder: `MPinProject>>outdatedWith:` checks every occurrence and
answers them for the CLI to print and the GUI to show in its table.

`MPinUpdater` chooses the update. By default it takes the newest version, which is the
first update that is not a moved tag. `projectName:` limits it to one baseline, `ref:` asks
for a ref by name (resolved with `resolve:`, without the finder), and `update:` gives it the
`MPinUpdate` the user chose in the GUI. The updater replaces the string and the ref comment
after it (`replacementStop`), so the next `outdated` compares with the new ref:

```smalltalk
'github://newapplesho/NeoYAML:ee7e23c59c8d45ddadcfa0968befa31f92c3726c/src' "v0.1.5"
```

`MPinScanner` reads the comment right after the string, on the same line. Only a comment that is a safe ref name (`MPinReference class>>isSafeName:`) becomes
`originalRef`. Any other comment, such as `"pinned for the 1.x line"`, is left as it is,
and the reference gets the status `no ref`.

### lock

`MPinLocker lock:` keeps a queue of occurrences, starting with those in your own baseline
(the root). For each occurrence it takes from the queue:

1. A reference inside a `spec for: ... do:` block for another platform is skipped and
   listed in the script (`skip:`). The platforms of the running image, its platform
   attributes, come from `platformAttributes`: `#common` and
   `MetacelloMCBaselineProject new platformAttributes`, such as
   `#squeakCommon #pharo #'pharo13.x' #'pharo13.0.x'` on Pharo 13. When the argument of
   `for:` is not a literal, the block counts as matching every platform.
2. A reference that cannot be pinned gets a warning: a non-GitHub repository,
   `spec project:`, a repository that is not a string literal, or a malformed description.
3. A `spec package: ... with:` is not locked, because Metacello locks projects, not
   packages. The locker warns when the package is not pinned.
4. If the project is already locked, the locker keeps the first SHA (the one closest to the
   root) and adds a `conflict:` warning when the new SHA differs.
5. Otherwise the locker gets the SHA from the resolver (or uses the one already in the
   reference) and adds an `MPinLockEntry`.
6. The locker downloads that project's baseline at the SHA, scans it and queues its
   occurrences, each remembering which baseline required it (`requiredBy`). It tries the
   Tonel file `BaselineOf<Name>/BaselineOf<Name>.class.st` first. Without one, it reads the
   baseline in FileTree: the resolver lists
   `BaselineOf<Name>.package/BaselineOf<Name>.class/instance/` with the GitHub contents API
   and downloads each method file (`fetchFileTree:baselineNamed:at:`), since a baseline
   such as Seaside's calls many other methods from `baseline:`. If the listing fails, it
   reads only `baseline..st`, the FileTree file for the `baseline:` method.

The locker stops after 500 baselines (`maxEntries:`), then sorts the entries so that every
dependency comes before the baselines that need it. When two baselines require each other,
it breaks the cycle where it finds it.

The script it writes has two steps:

```smalltalk
"1. Lock every baseline at its commit."
Metacello new
	baseline: 'NeoJSON';
	repository: 'github://svenvc/NeoJSON:11e274dd96dc9636cab90929937b7cd09719de7c/repository' "master, required by root";
	lock.
...
"2. Load them, dependencies first."
Metacello new
	baseline: 'NeoJSON';
	repository: 'github://svenvc/NeoJSON:11e274dd96dc9636cab90929937b7cd09719de7c/repository' "master, required by root";
	load.
...
```

Both steps are needed. In the test described in
[verification.md](verification.md#lock), the root project requires Mid, Mid requires Leaf,
and Mid asks for a different Leaf repository than the one in the lock:

| Script | Result when the root project is loaded afterwards |
|--------|---------------------------------------------------|
| lock only | Metacello prints `Project is locked, skipping.` and does not load Leaf |
| no lock, Leaf loaded first | `MetacelloConflictingProjectError` |
| lock, then load (this script) | Leaf stays at the locked repository; Mid and the root load |

## Front ends

Users work through the CLI or the GUI, which call the same core classes. Playground code
can call them too ([README](../README.md#playground)); `MPinProject` is the public
interface, with shortcuts such as `project outdated` and the `pinWith:`, `outdatedWith:`,
`updateWith:` and `lockWith:` they call.

### CLI

`MPinCommand` reads the command line and runs `check`, `pin`, `lock`, `outdated` or
`update`, on `src` when no directory is given. `--output` and `--package` take a value,
written as `--name value` or `--name=value` (`optionAt:`).

Pharo 12 and 13 read the command line differently from Pharo 14 and 15, so there are two
entry points.
Both just pass the arguments to `MPinCommand`.

- Pharo 12 and 13 use `MPinCommandLineHandler`. Pharo's own `STCommandLineHandler` runs
  any `.st` file on the command line as a script, and the file after `--output` ends with
  `.st`, so `MPinCommandLineHandler` has a higher priority (`priority` 1) to win over it.
- Pharo 14 and 15 use `MPinClapCommand`. From Pharo 14 on, every command line goes to Clap,
  Pharo's command-line parsing library,
  and Pharo no longer calls `CommandLineHandler` subclasses. Clap accepts `--output file`
  but not `--output=file`, which is why the docs always write `--output file` and
  `--package Name`.

### GUI

`MPinPresenter` has three parts (see the screenshots in the [README](../README.md#gui)):

- On the left, a filterable list of the `BaselineOf` classes in the image.
- On the right, a table of the `repository:` references in the selected baseline and
  their status. Below it are a status line, which counts the references by status and
  says what to do next, and then the Move to list and the Update button.
- At the bottom, a pane for the lock script.

Pin is enabled when the baseline has a reference that Pin would change, and Lock when it
has at least one reference. After Pin, the status line says that only the image changed
and that you need to commit with Iceberg.

Outdated is enabled when the baseline has a pinned GitHub baseline reference. The presenter
keeps the resolver that Outdated used (`checkResolver`), so Update and the check after it reuse the SHAs and
tags that resolver has cached. Selecting an outdated row fills the Move to list with its
updates, newest first. Update passes the chosen `MPinUpdate` to an `MPinUpdater`
(`update:`) and rewrites without asking GitHub again.

Lock shows the script in the pane, Save... writes it to a file you choose, and the label
above the pane says whether it is saved.

The GUI calls GitHub in the UI process, and the window does not respond until the calls
finish (see [ROADMAP.md](../ROADMAP.md)).

## Extending

To support another host, such as GitLab or Bitbucket:

1. Write a subclass of `MPinResolver` that implements `resolveSha:` (ref to SHA),
   `listTags:` (tag names and their SHAs), `defaultBranchOf:`, `fetch:path:at:` (download
   a file) and `listFiles:path:at:` (list a directory, for FileTree).
2. Change `MPinOccurrence>>unsupportedReason`, which currently rejects every host except
   GitHub.

To support another spec form, such as `spec project: 'X' with: [ ... ]`, start with
`MPinOccurrence>>unsupportedReason`, which rejects the forms other than `#baseline` and
`#package`, and `MPinLocker>>visit:`, which decides what `lock` does with each form. The
scanner already records the form of each occurrence (`kind`).

## Tests

No test uses the network.

- `MPinStubResolver` stands in for GitHub, answering SHAs, tags and remote baseline
  sources from dictionaries. `MPinTestFixtures` holds the sample baselines before `pin`
  (`baselineBody`) and after it (`pinnedBaselineBody`).
- `MPinUpdateTest` covers `outdated` and `update`: the ref comment, newer tags, branches
  that moved, moved tags, and rewriting a method source, a class in the image and a Tonel
  file. `MPinVersionTest` covers how tag names are read and ordered.
- `MPinGitHubResolverTest` runs the real resolver against local `ZnServer`s, set with
  `apiUrl:rawUrl:`.
- `MPinDirectoryProjectTest` writes to an in-memory file system (`FileSystem memory`), and
  `MPinImageProjectTest` uses an anonymous `BaselineOf` subclass.
- `MPinSecurityTest` covers data from outside: names and refs that try to inject code or
  change a request, class references in remote metadata, and the limits of `lock`.
- `MPinPlatformAndPackageTest` covers platform blocks, `spec package: ... with:` and
  FileTree, on disk and in `lock`.
- `MPinCommandTest` covers how the CLI reads its arguments (`--output file`,
  `--output=file` and `--package`).
