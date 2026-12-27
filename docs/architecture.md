# Architecture

`metacello-pin` reads Metacello baselines, finds every `spec repository: '...'` in them,
and asks GitHub for the commit SHA behind each GitHub reference. `pin` writes those SHAs
into the baseline. `lock` also follows the dependencies of the dependencies and writes the
SHA of each to `metacello.lock`, and `load` loads the project at those SHAs.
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
    MP["metacello-pin<br/>check · pin · lock · load · outdated · update"]
    GH[("GitHub<br/>commit SHAs, tags,<br/>dependencies' baselines")]
    O1["A report<br/>nothing is changed"]
    O2["Your baseline with SHAs<br/>commit it with Iceberg or git"]
    O3["metacello.lock<br/>and, with --output, a lock script"]
    O4["The project in the image<br/>at the SHAs in metacello.lock"]

    IN --> MP
    GH -.-> MP
    MP -->|check, outdated| O1
    MP -->|pin, update| O2
    MP -->|"lock (and update, if there is one)"| O3
    MP -->|load| O4
```

`metacello-pin` reads your baseline, asks GitHub what each reference points to, and
produces one of four things: a report (`check`, `outdated`), the same baseline with SHAs
in place of branches and tags (`pin`, `update`), a lock for the whole dependency tree
(`lock`), or the project loaded at the locked SHAs (`load`). For a directory with a
`metacello.lock`, `update` moves the SHAs in that file and leaves the baseline alone. Only
`load` loads code from your dependencies; the other commands just read it.

Inside, the commands go through the same chain of classes:

```mermaid
flowchart TB
    FE["CLI · GUI · Playground"]
    P["MPinProject<br/>MPinDirectoryProject (files) or MPinImageProject (a class)"]
    B["MPinBaselineSource<br/>reads and rewrites one BaselineOf class"]
    M["MPinBaselineMethod<br/>one method of that class"]
    S["MPinScanner<br/>finds each spec repository: and answers MPinOccurrences"]
    W["MPinPinner (pin) · MPinUpdateFinder, MPinUpdater (outdated, update) · MPinLocker (lock)"]
    R["MPinResolver<br/>MPinSchemeResolver passes each reference on to MPinGitHubResolver"]
    GH[("GitHub")]

    FE --> P --> B --> M --> S --> W --> R --> GH
```

The CLI reads files, the GUI reads classes in the image, and a Playground can use either.
Both kinds of source are `MPinProject`s, so the rest of the chain is shared. `check` stops
after the scanner. `pin` and `update` write back through the baseline sources (files on disk,
or recompiled classes to commit with Iceberg). `lock` writes `metacello.lock` in the CLI and
shows a lock script in the GUI. `load` locks first and then hands the result to `MPinLoader`.

## Packages

| Package | Role |
|---------|------|
| `MetacelloPin-Core` | Reading baselines, `check`, `pin`, `outdated` and `update`, and the abstract `MPinResolver`. Nothing in it is about one host |
| `MetacelloPin-GitHub` | `MPinGitHubResolver`, which asks GitHub |
| `MetacelloPin-Lock` | `lock` and `load`: the dependency graph, `metacello.lock` and the loader. It adds `lock` and `lockWith:` to `MPinProject`, and a few methods to `MPinOccurrence`, as extension methods |
| `MetacelloPin-CLI` | `MPinCommand`, which runs the commands, and `MPinCommandLineHandler`, the command line entry point on Pharo 12 and 13 |
| `MetacelloPin-Clap` | `MPinClapCommand`, the command line entry point on Pharo 14 and 15, loaded only `for: #(#'pharo14.x' #'pharo15.x')` (add new Pharo versions there) |
| `MetacelloPin-GUI` | `MPinPresenter`, a window built with Spec2, Pharo's UI framework |
| `MetacelloPin-Tests` | SUnit tests, with `MPinStubResolver` answering instead of GitHub |
| `BaselineOfMetacelloPin` | The groups `Core` (everything but the GUI and the tests), `GUI`, `Tests` and `default` (everything) |

```mermaid
flowchart TB
    Clap["MetacelloPin-Clap"] --> CLI["MetacelloPin-CLI"]
    CLI --> Lock["MetacelloPin-Lock"]
    GUI["MetacelloPin-GUI"] --> Lock
    Lock --> Core["MetacelloPin-Core"]
    GitHub["MetacelloPin-GitHub"] --> Core
```

An arrow means "needs"; `MetacelloPin-Tests`, which needs all but Clap, is left out.
`MetacelloPin-GitHub` and `MetacelloPin-Lock` need only the core, and the core knows neither of
them: it finds the resolver for a host at run time, by the scheme of the URL. The core has
four package tags: `Reading` (projects, sources, the scanner), `Pinning` (pin, outdated,
update), `Hosts` (the resolvers) and `Errors`.

The packages need nothing beyond a standard Pharo 12, 13, 14 or 15 image: RBParser for
Smalltalk code, TonelParser and STON for Tonel files and JSON, and Zinc for HTTP. The tests
pass on Pharo 12.0, 13.1, 14.0 and 15.0.

## Classes

### Data

| Class | What it holds |
|-------|---------------|
| `MPinReference` | One repository description, such as `github://owner/project:ref/path`, split into its parts |
| `MPinBaselineMethod` | One method of a baseline: its class name and source. It answers its `occurrences`, and with `occurrencesCalling:` the same with the requests of the methods it calls put in place |
| `MPinOccurrence` | One `spec repository: '...'` found in a baseline, plus what `pin`, `outdated` and `update` learn about it |
| `MPinVersion` | A version read from a tag name, such as `v1.2.3` |
| `MPinUpdate` | One version a pin can move to: the ref (`label`), its SHA and its `kind` |
| `MPinPlatforms` | The `spec for:` blocks around a reference, and whether they apply to a platform |
| `MPinOutcome` | What a command found or did: `MPinCheckOutcome` (outdated), `MPinChangeOutcome` (pin, update) or `MPinFailureOutcome`. It answers the `status` and `note` that a report shows |
| `MPinReport` | The references a command looked at. It prints each one with its status and note |
| `MPinDependency` | One request in the dependency graph: a name, a repository and its `MPinPlatforms` |
| `MPinBaseline` | One baseline of the project itself and its dependencies |
| `MPinLockEntry` | One project in `metacello.lock`: what was requested, its commit, the ref chosen with `update --package Name@ref` instead (`overrideRef`) and its own dependencies |
| `MPinLockfile` | The content of `metacello.lock`: the requests of every platform, and a commit for each project locked so far. `ston` is the text of the file, `script` the lock script |
| `MPinLockPlan` | What to load on one platform: the entries in load order (dependencies first), the requests without an entry and the warnings |

`MPinReference` knows whether the ref is a full 40-character SHA (`isPinned`) and whether
every part uses only allowed characters (`isWellFormed`). It answers its description with a
SHA as the ref (`pinnedTo:`), a copy with another ref (`withRef:`), and the path of
`BaselineOf<Name>` in the repository, for Tonel and for FileTree.

`MPinOccurrence` records its method (`location`), the project name and kind
(`#baseline`, `#project` or `#package`), the position of the string in the method, and the
comment right after the string (`refComment`). When that comment is a ref name, such as
`"master"`, `originalRef` answers it. `pin`, `outdated` and `update` leave their result in
`outcome`. The occurrence decides whether it can be pinned (`isPinnable`,
`unsupportedReason`) or updated (`canBeUpdated`) and builds the new string (`literalFor:`).

`MPinVersion` accepts one to four numbers with an optional leading `v` and compares them
numerically, so `v1.10.0` is newer than `v1.9.0`. Tags such as `v1.0.0-rc1` are not
versions.

The `kind` of an `MPinUpdate` is `#ref` (a ref someone named), `#tag` (a newer tag),
`#branch` (the pinned branch has new commits) or `#movedTag` (the pinned tag now points to
another commit).

`MPinLockEntry` prints its `Metacello new ...; lock.` and `...; load.` statements
(`print:requiredBy:on:`). `MPinLockfile>>script` answers the text of the lock script, and
`writeTo:`, which both the CLI and the GUI use, writes it to a temporary file and then moves
that file over the target. `writeStonTo:` does the same for `metacello.lock`, but only if the
text changed.

### Processing

| Class | What it does |
|-------|--------------|
| `MPinScanner` | Finds the `repository:` sends in a method source, a Tonel file or a FileTree method file |
| `MPinBaselineRun` | Follows a baseline as Metacello runs it and answers its requests in that order, for `lock` |
| `MPinRewriter` | The abstract class that replaces strings in a method source and records failures |
| `MPinPinner` | The rewriter for `pin`: gives each unpinned reference the SHA from the resolver |
| `MPinUpdater` | The rewriter for `update`: moves pins to other versions |
| `MPinLocker` | Builds an `MPinLockfile`: gets the commit of each project and reads its baseline there (see [lock](#lock)) |
| `MPinLockWalker` | Walks the dependency graph breadth-first and answers the `MPinLockPlan` for one platform |
| `MPinCommitChooser` | Decides whether a project keeps its commit from the previous lock file or gets a new one |
| `MPinLockfileReader` | Reads `metacello.lock` back into an `MPinLockfile`, checking every value |
| `MPinLoader` | Loads a project into the image as an `MPinLockPlan` says (see [load](#load)) |
| `MPinUpdateFinder` | Finds the versions a pinned reference can move to and records them on its occurrence (see [outdated and update](#outdated-and-update)) |
| `MPinProjectLock` | Finds, reads and writes the `metacello.lock` of a directory |
| `MPinResolver` | The abstract class for resolvers, with one subclass for each host |
| `MPinSchemeResolver` | Passes each reference on to the resolver for its scheme, such as `github` |
| `MPinGitHubResolver` | Gets SHAs, tags and default branches from the GitHub REST API, and remote baseline sources from `raw.githubusercontent.com` |
| `MPinSafeTonelParser` / `MPinSafeSTONReader` | Parse Tonel files, GitHub's answers and `metacello.lock`, but refuse to create the classes named in them |

`MPinScanner` parses each method with `RBParser`. For each `repository:` send, the enclosing
`spec baseline: 'Name' with: [...]`, or the same with `project:` or `package:`, gives the name
and kind. Every enclosing `spec for: ... do: [...]` gives a block of platform attributes, such
as `#pharo` or `#'pharo13.x'` (`MPinPlatforms>>blocks`, innermost first).

`MPinRewriter` works from the end of the method to the start, so the recorded positions of the
earlier strings stay valid (`pinSource:occurrences:`). Its subclasses choose the references
(`wants:`) and the commit for each one (`updateFor:`).

`MPinResolver>>resolve:` rejects any answer that is not a SHA, and `tagsOf:` drops every
tag whose name or SHA is not safe. Subclasses implement `resolveSha:`, `listTags:`,
`defaultBranchOf:`, `fetch:path:at:` and `listFiles:path:at:` (see [Extending](#extending)).
`MPinGitHubResolver` reads API answers with `MPinSafeSTONReader` and sends `GITHUB_TOKEN` to
the API when the variable is set. It follows GitHub's redirects for renamed repositories, but
only within the API.

### Errors

An `MPinError` says that a reference, a file or the network is at fault, and the user sees
its message. The commands handle no other error, so a bug keeps its stack trace.
`MPinSafeSTONReader class>>read:`, `MPinScanner>>parseTonel:` and
`MPinGitHubResolver>>request:with:` turn the errors of STON, TonelParser and Zinc into
`MPinError`s. The subclass `MPinNotFoundError` says that the host has no such repository, file
or ref, or doesn't show it without a token. Trying again later won't help.

`MPinUnparsableMethod` is a notification, not an error. `MPinScanner` signals it for a method
it can't parse. `check`, `pin`, `outdated` and `update` skip that method. `lock` does not
ignore it, because a project could be missing: in your own baseline it ends the `lock`, and
in a dependency's baseline it becomes a warning.

### Sources of baselines

`MPinProject` has two subclasses that answer the same messages: `occurrences`,
`pinWith: aResolver`, `lockWith: aResolver`, `outdatedWith: aResolver` and
`updateWith: anUpdater`. In the core, the subclasses only implement `sources`, which answers
an `MPinBaselineSource` for each baseline. `MetacelloPin-Lock` also overrides `lockWith:` in
`MPinDirectoryProject`, to start from its `metacello.lock`.

From the whole project down to one reference:

```mermaid
classDiagram
    direction TB
    class MPinProject {
        <<abstract>>
    }
    class MPinBaselineSource {
        <<abstract>>
    }
    class MPinFileBaselineSource {
        <<abstract>>
    }
    MPinProject <|-- MPinDirectoryProject
    MPinProject <|-- MPinImageProject
    MPinProject "1" --> "*" MPinBaselineSource : sources
    MPinBaselineSource <|-- MPinImageBaselineSource
    MPinBaselineSource <|-- MPinFileBaselineSource
    MPinFileBaselineSource <|-- MPinTonelBaselineSource
    MPinFileBaselineSource <|-- MPinFileTreeBaselineSource
    MPinBaselineSource "1" --> "*" MPinBaselineMethod : methods
    MPinBaselineMethod "1" --> "*" MPinOccurrence : occurrences
    MPinOccurrence --> MPinReference : reference
    MPinOccurrence --> MPinPlatforms : platforms
```

For Playground code, `MPinProject` also has shortcuts named after the CLI commands:
`check`, `pinAll`, `outdated`, `update`, `updatePackage:`, `updatePackage:to:` and `lock`.
They use `MPinResolver default` unless `resolver:` set another one. `lock` answers an
`MPinLockfile`, and the others an `MPinReport`, which prints each reference and its note. The
CLI prints through `MPinReport` too, so both print the same lines.

| Class | Reads | `pin` and `update` write |
|-------|-------|--------------|
| `MPinTonelBaselineSource` | A `BaselineOf*.class.st` file | The changed methods in the file, through a temporary file moved over the original |
| `MPinFileTreeBaselineSource` | The instance method files in a `BaselineOf*.class` directory | The source after the protocol line, in the same way |
| `MPinImageBaselineSource` | The methods of a `BaselineOf` subclass in the image | Each changed method, recompiled in its protocol (commit the change with Iceberg) |

`MPinDirectoryProject` looks for both kinds of files in its directory and below, except in
hidden folders and `pharo-local`. A class counts only if its superclasses can lead to
`BaselineOf` (an unknown superclass can), so a test class named `BaselineOfMyProjectTest` is
not a baseline. `MPinImageProject` has one class. The two file formats share the superclass
`MPinFileBaselineSource`, which finds the superclass of a baseline among the other baselines
of the directory.

A baseline can inherit from another one. `check` and `pin` look at each class alone, since the
superclass has its own line in the report. `lock` needs what Metacello would load, so
`MPinBaselineRun` runs the baseline as Metacello does. It starts from the first `<baseline>`
method of the class or its superclasses, and puts the requests of each method sent to `self`
or `super` where the send is, inside the `spec for:` blocks around it. A method that nothing
sends is left out. The requests come in the order Metacello meets them, which counts, because
the last of equally specific requests wins. A `baseline:` without `super baseline: spec` hides
the one of its superclass. A class with no method to start from, such as a superclass that
only holds helpers, has no requests of its own.

## Flows

### check

```
MPinDirectoryProject occurrences
  ├─ for each BaselineOf*.class.st: MPinTonelBaselineSource occurrences
  │    └─ for each MPinBaselineMethod: MPinScanner → repository: sends → MPinOccurrence
  └─ for each BaselineOf*.class: MPinFileTreeBaselineSource occurrences
       └─ for each instance/*.st, the source after the protocol line: the same
```

`check` works offline. The CLI prints one line per occurrence and exits with status 1 if
any of them needs a pin.

### pin

```mermaid
sequenceDiagram
    participant C as MPinCommand
    participant D as MPinDirectoryProject
    participant P as MPinTonelBaselineSource
    participant M as MPinBaselineMethod
    participant N as MPinPinner
    participant R as MPinResolver
    C->>D: pinWith: resolver
    loop each baseline
        D->>P: rewriteWith: pinner
        loop each method
            P->>M: occurrences
            M-->>P: occurrences, found by MPinScanner
            P->>N: pinSource:occurrences:
            loop occurrences needing a pin, last first
                N->>R: refLabelFor: / resolve:
                R-->>N: "master" / 11e274dd…
                N->>N: replace the string at its position
            end
            N-->>P: the new method source
            P->>P: replace the method body (only if it appears once)
        end
        P->>P: if anything changed, write a temp file and move it over the original
    end
    D-->>C: all occurrences, with a SHA or an error
```

Only the string changes; the rest of the method, formatting included, stays as it was:

```smalltalk
with: [ spec repository: 'github://svenvc/NeoJSON:11e274dd96dc9636cab90929937b7cd09719de7c/repository' "master" ].
```

Running `pin` again changes nothing, because it skips references that are already SHAs.

### outdated and update

This is how both work on the pins in a baseline. With a `metacello.lock`, `update` works on
that file instead (see [Locking again](#locking-again)).

```mermaid
sequenceDiagram
    participant U as MPinUpdater
    participant F as MPinUpdateFinder
    participant R as MPinResolver
    U->>F: check: occurrence
    alt the ref comment is a version, such as "v0.1.3"
        F->>R: tagsOf:
        R-->>F: v0.1.5 -> ee7e23c…, v0.1.4 -> 9e4910f…, …
        F->>F: the tags with a higher version, newest first, then the pinned tag if it moved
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
first update that is not a moved tag. `projectName:` limits it to one project, `ref:` asks
for a ref by name (resolved with `resolve:`, without the finder), and `update:of:` gives it
the `MPinUpdate` and the reference the user chose in the GUI. The updater replaces the
string and the ref comment after it (`replacementStop`), so the next `outdated` compares with
the new ref:

```smalltalk
'github://newapplesho/NeoYAML:ee7e23c59c8d45ddadcfa0968befa31f92c3726c/src' "v0.1.5"
```

`MPinScanner` reads the comment right after the string, on the same line. Only a comment that
is a safe ref name (`MPinReference class>>isSafeName:`) becomes `originalRef`. With any other
comment, such as `"pinned for the 1.x line"`, or none, `outdated` gives the reference the
status `no ref`.

### lock

Locking has two parts. The lock file is a graph: every baseline in the tree with everything
it asks for, on any platform, and the commit of each project. A project that only another
platform needs gets its commit when `lock` runs there. The plan (`MPinLockPlan`) is what to
load from the graph on one platform. `MPinLockWalker` makes the plan, both when `MPinLocker`
builds the graph and when a finished lock file is read, so the two always agree.

These classes hold the graph and the plan:

```mermaid
classDiagram
    direction LR
    MPinLockfile "1" --> "*" MPinBaseline : baselines
    MPinLockfile "1" --> "*" MPinLockEntry : projects
    MPinBaseline "1" --> "*" MPinDependency : asks for
    MPinLockEntry "1" --> "*" MPinDependency : asks for
    MPinLockfile ..> MPinLockPlan : planFor
    MPinLockPlan "1" --> "*" MPinLockEntry : entries
```

This is how the locker builds them:

```mermaid
sequenceDiagram
    participant P as MPinProjectLock
    participant L as MPinLocker
    participant W as MPinLockWalker
    participant C as MPinCommitChooser
    participant R as MPinResolver
    P->>L: lockBaselines:
    alt the previous lock file is up to date and complete, and this is not an update
        L-->>P: the previous MPinLockfile
    else
        loop all roots together, then each root
            L->>W: planFor:of:platform:entries:
            loop each request, breadth-first
                W->>L: entryFor: dependency
                L->>C: entryFor: dependency
                opt not in the previous lock file, or to be updated
                    C->>R: resolve:
                    R-->>C: SHA
                end
                C-->>L: MPinLockEntry
                opt a new entry, or one whose baseline could not be read before
                    L->>R: fetch:baselineNamed:at:
                    R-->>L: its baseline, read for more dependencies
                end
                L-->>W: MPinLockEntry
            end
            W-->>L: MPinLockPlan
        end
        L-->>P: a new MPinLockfile
    end
```

`MPinLocker` turns the `MPinOccurrence`s of each baseline into `MPinDependency`s and starts
the walker at your own baselines (the roots). The walker keeps a queue of requests. From the
dependencies of one baseline it takes those for its platform:

- A request inside a `spec for: ... do:` block for another platform is listed as skipped.
  The platforms of the running image come from `platformAttributes`: `#common` and
  `MetacelloMCBaselineProject new platformAttributes`, such as
  `#squeakCommon #pharo #'pharo13.x' #'pharo13.0.x'` on Pharo 13. When the argument of
  `for:` is not a literal, the block counts as matching every platform.
- If a baseline names a project more than once, the most specific block wins, as in
  Metacello: `#'pharo13.x'` before `#pharo` before `#common`
  (`MPinPlatforms>>specificityOn:`). Of equally specific ones, the last wins.

Then, for each request in the queue:

1. In a plan for one root, a request for that root gets no entry: the copy on disk is the one
   to use. A package with the same name is not the root (`MPinDependency>>isPackage`).
2. A request that can't be locked gets a warning: a repository on an unsupported host,
   `spec project:`, a repository that is not a string literal, a malformed description, or a
   `spec package: ... with:` that isn't pinned, because Metacello locks projects, not
   packages. A pinned one goes into the plan's `packages`, so that `MPinLoader` accepts its
   commit for the packages of its repository. If a project request names another baseline
   of your project, such as one at `tonel://...`, the walker goes on with that baseline
   instead.
3. If the plan already has that project, it keeps the entry (the one closest to the root)
   and adds a `conflict:` warning when the request names another repository or ref.
4. Otherwise it asks the locker for the `MPinLockEntry`. The locker gets the commit from
   `MPinCommitChooser`, downloads the project's baseline at that commit and runs it with
   `MPinBaselineRun`, without its superclasses. If specs may come from a superclass (no
   method to start from, or a Tonel class whose superclass isn't `BaselineOf`), the entry
   gets a `#warning`. It tries the Tonel file `BaselineOf<Name>/BaselineOf<Name>.class.st`
   first. Without one, it reads the baseline in FileTree: the resolver lists
   `BaselineOf<Name>.package/BaselineOf<Name>.class/instance/` with the GitHub contents API
   and downloads each method file (`fetchFileTree:baselineNamed:at:`), since a baseline such
   as Seaside's calls many other methods from `baseline:`. If there is no such directory, it
   tries only `baseline..st`, the FileTree file for the `baseline:` method.

The locker makes one plan for all roots together and one for each root, since `load
--baseline Name` can give a project another version than loading everything does.

The resolver signals `MPinNotFoundError` when the host says that something doesn't exist, and
a plain `MPinError` for every other failure, such as no connection or a rate limit. Only the
first can become a warning; the second ends the `lock`, so a temporary failure never leaves a
lock file with projects missing. A tree with more than 500 projects (`maxEntries:`) ends it
too. So does a directory without a baseline (`MPinProjectLock`), a baseline that can't be
parsed, or two baselines with the same name, such as a Tonel copy and an old FileTree one
(`MPinProject>>baselinesToLock`). `load` goes through the same method, so it can't load one
copy after `lock` followed the other.

The walker sorts the entries so that every dependency comes before the baselines that need
it. When two baselines require each other, it breaks the cycle where it finds it.

#### Locking again

`MPinProjectLock` gives the locker the `MPinLockfile` read from `metacello.lock`
(`previous:`). It looks for the file in its directory and the ones above, up to the root of
the git repository (`file`). The file names the directory it is for (`#directory`), and
using it for another one signals `MPinError`.

`metacello.lock` has your own baselines and what they ask for under `#baselines`, and the
projects under `#projects`. The lock file is up to date if the baselines still ask for the
same and every request on this platform has a commit (`isUpToDateWith:`). The order of the
requests only counts between those for the same project, where the last one can win. The
commits pin everything below them, so no network is needed, and the locker answers the file
as it is. `--locked` makes the same two checks; `load --locked` checks only the plan of the
baseline it loads.

An entry with a `#warning` is one whose baseline couldn't be read in full. Without `--locked`,
the locker tries to read it again each time (`readAgain:`) and keeps the entry if that fails.

Otherwise the locker walks the tree as above, but keeps the previous entry of a request with
the same name and repository description, including the ref (`MPinLockEntry>>isFor:`).

`updateAll` and `update:to:`, which the `update` command uses, resolve every project or one
again. A branch moves to its newest commit. A version tag isn't supposed to move: if it did,
the entry keeps its commit and the command prints a warning, unless `update:to:` names the
tag. A ref that looks like a version and is not in the tag list counts as a tag, unless the
host has a branch of that name (`hasBranch:`). `update:to:` records its ref as
`#overriddenBy`, so that the next `updateAll` goes back to the ref in the baseline. A SHA in
the baseline always stays; `update:to:` fails only if every request for that name is a SHA.

Entries that only another platform needs stay as they are (`entriesForOtherPlatforms:`). That
includes a version that lost a conflict on this platform, since it may be the one to load on
another. When a project that was locked before isn't found, or a baseline can't be read in
full and a project would disappear from the lock, the locker signals `MPinError` and
`metacello.lock` stays as it was.

#### The lock script

The script that `--output` writes has two steps:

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

If a dependency requires the root project, the plan of a single root has `requiresRoot`. The
script can't lock the root, since it doesn't know where it will be loaded from, so it starts
with a `WARNING` that asks the reader to lock it first (`MPinLockPlan>>scriptWarnings`).

Both steps are needed. In the test described in
[verification.md](verification.md#lock), the root project requires Mid, Mid requires Leaf,
and Mid asks for a different Leaf repository than the one in the lock:

| Script | Result when the root project is loaded afterwards |
|--------|---------------------------------------------------|
| lock only | Metacello prints `Project is locked, skipping.` and does not load Leaf |
| no lock, Leaf loaded first | `MetacelloConflictingProjectError` |
| lock, then load (this script) | Leaf stays at the locked repository; Mid and the root load |

### load

`MPinCommand>>load` locks as above, writes `metacello.lock` (not with `--locked`), and hands
the plan for the chosen baseline (`MPinLockfile>>planFor:`) to `MPinLoader`, which does what
the lock script does and then loads the root baseline from its directory (`tonel://` or
`filetree://`). If a dependency depends on the root project itself, the copy in the directory
is used, not the one on GitHub.

```mermaid
sequenceDiagram
    participant C as MPinCommand
    participant F as MPinLockfile
    participant L as MPinLoader
    participant M as Metacello
    C->>C: lock, or with --locked only check metacello.lock
    C->>F: planFor: baseline name
    F-->>C: MPinLockPlan for this Pharo version
    C->>L: load:baseline:repository:
    L->>L: stop if a project has no commit, or is loaded from elsewhere
    loop each entry
        L->>M: lock at its SHA
    end
    loop each entry, dependencies first
        L->>M: load at its SHA
    end
    L->>M: load the root baseline from its directory
    L->>L: check that the locked commits were loaded
```

Metacello keeps code that is already loaded, even after a lock on another commit. Its
registry doesn't show this: it has the new repository description as soon as that is locked.
The loader therefore asks Iceberg, which records the commit each package was loaded from
(`loadedCommitsOf:`). The loader:

- stops before it starts if a project has no commit, because it wasn't found or is private;
- stops too if the image has packages of a locked project from another commit,
  or the project is registered with another description, such as a local directory;
- checks afterwards that the packages came from the locked commit.

It stops with an `MPinError` in each case.

The copies of libraries that come with Pharo, such as Microdown, have no GitHub remote in
Iceberg and don't count as loaded; Metacello replaces them.

Monticello leaves out classes whose superclass or trait is missing and only shows a warning.
The loader signals `MPinError` when that happens to the root project, and the command prints
a warning when it happens to a dependency.

After a successful `load`, the command line entry points save the image and quit
(`shouldSaveImage`).

## Front ends

Users work through the CLI or the GUI, which call the same core classes. Playground code
can call them too ([README](../README.md#playground)); `MPinProject` is the public
interface, with shortcuts such as `project outdated` and the `pinWith:`, `outdatedWith:`,
`updateWith:` and `lockWith:` they call.

### CLI

`MPinCommand` reads the command line and runs `check`, `pin`, `lock`, `load`, `outdated` or
`update`, on `src` when no directory is given. `commands` lists the options of each one; any
other option fails before anything runs. `--output`, `--lockfile`, `--package` and
`--baseline` take a value, written as `--name value` or `--name=value` (`optionAt:`).

Pharo 12 and 13 read the command line differently from Pharo 14 and 15, so there are two
entry points. Both just pass the arguments to `MPinCommand`.

- Pharo 12 and 13 use `MPinCommandLineHandler`. Pharo's own `STCommandLineHandler` runs
  any `.st` file on the command line as a script, and the file after `--output` ends with
  `.st`, so `MPinCommandLineHandler` has a higher priority (`priority` 1) to win over it.
- Pharo 14 and 15 use `MPinClapCommand`. From Pharo 14 on, every command line goes to Clap,
  Pharo's command-line parsing library, and Pharo no longer calls `CommandLineHandler`
  subclasses. Clap accepts `--output file` but not `--output=file`, which is why the docs
  always write `--output file` and `--package Name`.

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

Outdated is enabled when the baseline has a pinned reference. The presenter keeps the
resolver that Outdated used (`checkResolver`), so the check after Update reuses the SHAs and
tags that resolver has cached. Selecting an outdated row fills the Move to list with its
updates, newest first. Update passes the chosen `MPinUpdate` to an `MPinUpdater`
(`update:of:`) and rewrites without asking GitHub again.

Lock shows the script in the pane, Save... writes it to a file you choose, and the label
above the pane says whether it is saved.

The GUI calls GitHub in the UI process, and the window does not respond until the calls
finish (see [ROADMAP.md](../ROADMAP.md)).

## Extending

To support another host, such as GitLab or Bitbucket, write a subclass of `MPinResolver`, best
in its own package like `MetacelloPin-GitHub`. It implements:

- on the class side, `scheme` (such as `'gitlab'`) and `projectKeyOfRemote:` (the URL of a git
  remote to `owner/project`, for `load`);
- `resolveSha:` (ref to SHA), `listTags:` (tag names and their SHAs), `hasBranch:`,
  `defaultBranchOf:`, `fetch:path:at:` (download a file) and `listFiles:path:at:` (list a
  directory, for FileTree).

Nothing else changes: `MPinResolver class>>classFor:` finds the subclass by its scheme.

To support another spec form, such as `spec project: 'X' with: [ ... ]`, start with
`MPinOccurrence>>unsupportedReason`, which rejects the forms other than `#baseline` and
`#package`, and `MPinOccurrence>>notLockedReason`, which says why `lock` can't lock a form. The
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
- `MPinDirectoryProjectTest` mostly writes to an in-memory file system (`FileSystem memory`), and
  `MPinImageProjectTest` uses an anonymous `BaselineOf` subclass.
- `MPinSecurityTest` covers data from outside: names and refs that try to inject code or
  change a request, class references in remote metadata, and the limits of `lock`.
- `MPinPlatformAndPackageTest` covers platform blocks, `spec package: ... with:` and
  FileTree, on disk and in `lock`.
- `MPinLockfileTest` covers `metacello.lock`: writing, reading, locking again, updating and
  loading, with `MPinStubLoader` in place of Metacello.
- `MPinCommandTest` covers how the CLI reads its arguments (`--output file`,
  `--output=file`, `--package` and options without a value), and runs `lock`, `load` and
  `update` in a temporary directory.
- `MPinPresenterTest` presses Pin, Lock, Outdated and Update without opening the window.
- `MPinProjectShortcutsTest` covers the Playground shortcuts.

The other test classes are named after the class they test.
