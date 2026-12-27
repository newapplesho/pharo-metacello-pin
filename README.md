# pharo-metacello-pin

Pin the dependencies of your Pharo Metacello baselines to commit SHAs, and keep them up to
date.

## Why

Metacello baselines usually point at a branch or a tag, or at nothing, which means the
default branch. Here is `BaselineOfAWS` from
[aws-sdk-smalltalk v2.1.0](https://github.com/newapplesho/aws-sdk-smalltalk/blob/v2.1.0/src/BaselineOfAWS/BaselineOfAWS.class.st):

```smalltalk
spec
	baseline: 'NeoJSON'
	with: [ spec repository: 'github://svenvc/NeoJSON/repository' ].

spec baseline: 'XMLParser' with: [
	spec repository:
		'github://pharo-contributions/XML-XMLParser:master/src' ].
```

Branches move with every push, and tags can be moved or deleted. Load this baseline today
and next month and you may get different code. A bad push upstream, whether a mistake or a
compromised account, lands in your image although you changed nothing. Your dependencies'
baselines have the same problem, and you can't edit those.

The part after the `:` in a repository string (`master` above) is the ref. A repository
string whose ref is a full 40-character commit SHA is pinned. `metacello-pin` replaces
each ref with the SHA of the commit it points to now and keeps the old ref as a comment:

```smalltalk
spec
	baseline: 'NeoJSON'
	with: [ spec repository: 'github://svenvc/NeoJSON:11e274dd96dc9636cab90929937b7cd09719de7c/repository' "master" ].

spec baseline: 'XMLParser' with: [
	spec repository:
		'github://pharo-contributions/XML-XMLParser:26a888381174c154b02e908f27d9d5eead3d04ec/src' "master" ].
```

Only the string changes; the rest of the method keeps its formatting. aws-sdk-smalltalk
has used this form since
[v2.1.1](https://github.com/newapplesho/aws-sdk-smalltalk/blob/v2.1.1/src/BaselineOfAWS/BaselineOfAWS.class.st).

The tool has six commands:

| Command | What it does |
|---|---|
| `check` | Lists the references (each `spec repository: '...'` string) and exits with status 1 if one isn't pinned. Meant for CI. |
| `pin` | Rewrites your baselines as above. |
| `lock` | Records the commit of every project in the dependency tree, including your dependencies' dependencies, in `metacello.lock`. |
| `load` | Loads your project at the commits in `metacello.lock`, much like `cargo build`. |
| `outdated` | Lists newer versions of your pins. |
| `update` | Moves the commits in `metacello.lock`, like `cargo update`, or without that file, the pins in your baselines. |

### pin or lock?

`pin` edits your `BaselineOf*` sources, so everyone who loads your project gets the same
versions. It can only reach the dependencies your baseline names directly. `lock` leaves
the sources alone and covers the whole tree, but only for someone who loads the project
with `metacello-pin load` (or evaluates the [lock script](#lock-script)). A plain
`Metacello new ... load` does not read `metacello.lock`.

Which one you want depends on whether other projects load yours.

**Applications** (nothing else depends on your baseline): commit `metacello.lock` and load
with `load`. The baseline can keep naming branches and tags. If people also load it with
plain Metacello, `pin` it too; nobody else loads your baseline, so your pins can't clash
with anyone's.

**Libraries**: use `metacello.lock` for your own CI and don't pin the published baseline.
Projects that load your library don't see its `metacello.lock`. Metacello
can't tell which of two SHAs is newer, so two different descriptions of the same project
count as a conflict. If your library pins NeoJSON at one commit and another library in the
same application names a different commit, or `master`, loading the second one signals
`MetacelloConflictingProjectError` (see [docs/verification.md](docs/verification.md#lock)),
and the application has to pick a side with `onConflict:`. Leave the choice of versions to
the application at the end of the chain. When the application runs `lock`, references it
has already pinned keep their SHAs.

### What it understands

| In a baseline | `check`, `pin`, `outdated`, `update` | `lock` |
|---|---|---|
| `spec baseline: 'X' with: [ spec repository: 'github://...' ]` | Yes | Locks it and follows its baseline |
| `spec package: 'X' with: [ spec repository: 'github://...' ]` | Yes | Warns if it isn't pinned: Metacello can't lock a package, so pin it in the baseline that names it |
| References in `spec for: #gemstone do: [ ... ]` and other platform blocks | Yes; `check` shows the platform, e.g. `(for #gemstone)` | Locks those for the platform of the image running `lock` (`#pharo`, `#'pharo13.x'`, ...) and lists the rest as skipped |
| Repositories other than `github://`, and `spec project:` | Reported as `unsupported` | Reported as a warning |

Baselines can be in Tonel or FileTree (the two formats Pharo uses to store code in Git),
both on disk and in the dependencies `lock` downloads. `lock` reads a baseline the way
Metacello runs it: from the `<baseline>` method, with each method it calls in place of the
call and inside the `spec for:` blocks around it. A method that nothing calls doesn't count,
and neither does a superclass that only holds helpers, since Metacello never runs it on its
own. If the folder has two copies of one baseline, say a Tonel one and an old FileTree one,
`lock` and `load` stop and name both: point them at a folder with only one.
For a FileTree dependency, `lock` downloads every instance method of the baseline class, since
some baselines (Seaside's, for one) spread their specs over many methods. It doesn't download
the superclass of a dependency's baseline. When it can tell that specs may come from there,
the entry in `metacello.lock` gets a warning.

`metacello.lock` can be shared by several Pharo versions: it records the references for
every platform, but only looks up those for the image that runs `lock`. If a baseline in
the tree asks for a project on one version only, run `lock` once on each version you build
for; commits already in the file stay. Until then `--locked` fails on the other version and
names the project that has no commit.

`load` and the lock script load each dependency's default group, even if your baseline asks
for less with `loads:`.

## Install

```smalltalk
Metacello new
	baseline: 'MetacelloPin';
	repository: 'github://newapplesho/pharo-metacello-pin/src';
	load.
```

Groups: `Core` (everything but the GUI and the tests), `GUI`, `Tests`, and `default`, which
has all of them.

## CLI

Run these with an image that has metacello-pin loaded. `src` is the directory that holds
your `BaselineOf*` package.

```sh
./pharo Pharo.image metacello-pin check src      # exit 1 if a reference isn't pinned
./pharo Pharo.image metacello-pin pin src        # replace refs with SHAs in the BaselineOf* files
./pharo Pharo.image metacello-pin lock src       # write or refresh metacello.lock
./pharo Pharo.image metacello-pin load src       # lock, load the project, save the image
./pharo Pharo.image metacello-pin load src --locked   # for CI: fail if metacello.lock is out of date
./pharo Pharo.image metacello-pin outdated src   # exit 1 if a newer version exists
./pharo Pharo.image metacello-pin update src     # move to the newest commits or versions
./pharo Pharo.image metacello-pin update src --package NeoYAML          # just NeoYAML
./pharo Pharo.image metacello-pin update src --package NeoYAML@v0.1.4   # to that version
```

Set `GITHUB_TOKEN` to get a higher GitHub API rate limit.

## Keeping pins up to date

This section is about pins in baselines. With a `metacello.lock`, `update` changes that file
instead; see [Lock file](#lock-file). `outdated` looks at the baselines only.

`outdated` and `update` work from the comment that `pin` leaves after each SHA:

| Comment | A newer version is | Example |
|---|---|---|
| A version tag, like `"v1.2.0"` or `"1.2"` | A tag with a higher number | `v0.1.3 -> v0.1.5 (ee7e23c), v0.1.4 (9e4910f)` |
| A branch, like `"master"` | A new commit on the branch | `main -> main moved to 1a2b3c4` |
| None | Unknown; the status is `no ref` | |

`outdated` doesn't change anything. It exits with status 1 when something is out of date,
which makes it easy to run on a schedule in CI:

```console
$ ./pharo Pharo.image metacello-pin outdated src
[outdated] BaselineOfDemo>>baseline: GoogleCloud github://newapplesho/google-cloud-smalltalk:2edbfd56553373665b2796ddc333b43e743f8c8e/src
    v0.0.5 -> v0.0.8 (4fd9136), v0.0.7 (ba1babe), v0.0.6 (8ab235b)
[outdated] BaselineOfDemo>>baseline: NeoYAML github://newapplesho/NeoYAML:67e83f6eaacc99557c8193b6169571da0a28e045/src
    v0.1.3 -> v0.1.5 (ee7e23c), v0.1.4 (9e4910f)
[up to date] BaselineOfDemo>>baseline: NeoJSON github://svenvc/NeoJSON:11e274dd96dc9636cab90929937b7cd09719de7c/repository
    master has no new commits
2 outdated, 0 failed baseline reference(s)
```

`update` rewrites the SHA and the comment together:

```smalltalk
"before"
spec repository: 'github://newapplesho/NeoYAML:67e83f6eaacc99557c8193b6169571da0a28e045/src' "v0.1.3" ].
"after metacello-pin update src --package NeoYAML"
spec repository: 'github://newapplesho/NeoYAML:ee7e23c59c8d45ddadcfa0968befa31f92c3726c/src' "v0.1.5" ].
```

- With `--package Name`, only that baseline moves. `--package Name@ref` moves it to any tag
  or branch, older ones included.
- Pre-release tags such as `v1.0.0-rc1` are never picked automatically; ask for them with
  `--package Name@v1.0.0-rc1`.
- If a pinned tag now points to a different commit, `outdated` prints
  `WARNING: a tag moved`. Tags aren't supposed to move, so treat it as a possible mistake
  or attack upstream. `update` won't follow it unless you name the tag.
- After updating, review the diff and run your tests.

## Lock file

`metacello.lock` works like `Cargo.lock`. Your baseline says what you want (a branch or a
tag); the lock file says which commit that is. Commit it to git. It is in the root of the
git repository (or in `dir` outside git), and one entry looks like this:

```
{
	#name : 'XMLWriter',
	#repository : 'github://pharo-contributions/XML-XMLWriter:v3.1.x/src',
	#commit : '68489c67c22a433c4a0edd1c6e6610b33a1c4dad',
	#dependencies : [
		{
			#name : 'OrderPreservingDictionary',
			#repository : 'github://pharo-contributions/OrderPreservingDictionary:v1.6.x/src'
		}
	]
}
```

The file is STON, the notation Pharo uses for its own metadata. It is sorted by name, so
moving one dependency changes one entry.

A lock file belongs to one directory of baselines. If your repository has several projects,
give each its own file the first time; after that, the commands find the nearest one in
`dir` or above it:

```sh
./pharo Pharo.image metacello-pin lock app/src --lockfile app/metacello.lock
```

| Command | What happens to the commits |
|---|---|
| `lock`, `load` | They stay. Only a project that is new, or whose ref you changed in the baseline, is resolved. If the baselines didn't change, and every project was found and its baseline could be read, GitHub isn't asked at all. |
| `lock --locked`, `load --locked` | They stay, and the file isn't written. The command fails if the baselines changed since the last `lock`, or if a project has no commit, for example because GitHub didn't have it. With `load --baseline Name`, only the projects that `Name` needs count. |
| `update` | Every branch moves to its newest commit. A ref that looks like a version, such as `v1.2.0`, stays unless GitHub has a branch of that name; if the tag points to another commit now, you get a warning. |
| `update --package Name` | Only `Name` is resolved again. |
| `update --package Name@ref` | `Name` moves to that tag, branch or SHA, and stays there until the next `update`, which goes back to the ref in the baseline. |

A project whose SHA is written in a baseline keeps that SHA; `update` doesn't move it. If
another baseline asks for the same project by a branch or tag, that request still moves.

If GitHub can't be reached or one of your baselines has a syntax error, the command fails
and `metacello.lock` stays as it was. A project that doesn't exist on GitHub is only a
warning for `lock`; `load` stops before it loads anything.

`load` locks every project, loads them, loads your baseline from `dir`, and saves the
image. Use a new image each time the lock file changes: Metacello keeps code that is
already loaded, so `load` stops when the image has another version of a locked project. It
also fails, without saving the image, when classes of your project couldn't be loaded
because a superclass is missing. If `dir` has several baselines, choose one with
`--baseline Name`; only its dependencies are loaded.

### Lock script

`lock --output metacello.lock.st` also writes the lock as Smalltalk, for images without
metacello-pin: Metacello statements that you evaluate with
`CodeImporter evaluateFileNamed:`. Here is the output for aws-sdk-smalltalk v2.1.0,
shortened:

```smalltalk
"Generated by metacello-pin. Do not edit by hand.
 Evaluate this script, then load the project as usual."

"Skipped, for another platform: Cryptography, required by root (for #'pharo3.x')"

"1. Lock every baseline at its commit."

Metacello new
	baseline: 'BitmapCharacterSet';
	repository: 'github://pharo-contributions/BitmapCharacterSet:62ee106d7960646fa5b85577fe83f920a6bb6672/src' "v1.2.x, required by XMLParser";
	lock.
...

"2. Load them, dependencies first."

Metacello new
	baseline: 'BitmapCharacterSet';
	repository: 'github://pharo-contributions/BitmapCharacterSet:62ee106d7960646fa5b85577fe83f920a6bb6672/src' "v1.2.x, required by XMLParser";
	load.
...
```

The header is followed by a `WARNING` for each dependency that couldn't be locked (one on
smalltalkhub, say), which Metacello will load from wherever its baseline points, and a
`Skipped` line for each reference meant for another platform. Section 1 locks every
baseline in the tree; section 2 loads them, dependencies first. The comment after each
repository gives the original ref and which baseline asked for it: `root` is your own baseline, and
`pinned` means the ref was already a SHA.

If a dependency requires your own project, the script starts with a `WARNING` that says so.
The script can't lock your project, because only you know where you load it from: before you
evaluate the script, lock it to that copy with
`Metacello new baseline: 'MyProject'; repository: '...'; lock`. `load` does this itself.

The script loads as well as locks because Metacello ignores a locked project that isn't
loaded yet. Evaluate it, then load your project as usual (replace `MyProject` and its
repository):

```smalltalk
CodeImporter evaluateFileNamed: 'metacello.lock.st'.
Metacello new baseline: 'MyProject'; repository: 'github://me/my-project/src'; load.
```

The locked versions stay, even when a dependency asks for another version of a locked
project ([docs/verification.md](docs/verification.md#lock)).

## GUI

Open it from the World menu (Library > Metacello Pin), or evaluate `MPinPresenter new open`.

![The Metacello Pin window with a baseline selected](docs/images/gui-baseline.png)

Pick a baseline on the left (the list can be filtered) to see its repository references
and their status on the right. The line under the table sums them up and suggests the
next step.

- **Pin** recompiles the baseline in the image. Commit the change with Iceberg, Pharo's Git
  tool.
- **Lock** shows the lock script for the selected baseline below the table, and
  **Save...** writes it to a file.

### Updating pins in the GUI

**Outdated** asks GitHub for newer versions. They appear in the Note column, newest first,
and the first outdated row is selected.

![After Outdated: NeoYAML is selected and v0.1.4 is chosen in the Move to list](docs/images/gui-outdated.png)

Choose a version in the Move to list (it doesn't have to be the newest) and press
**Update**. The baseline is recompiled and checked again:

![After Update: NeoYAML is at v0.1.4, and v0.1.5 is still offered](docs/images/gui-updated.png)

As with Pin, commit the change with Iceberg, and press Lock again if you keep a lock
script. `make screenshots` retakes these pictures
([docs/development.md](docs/development.md#screenshots)).

## Playground

Most of what the CLI and the GUI do is available from a Playground. `load` is CLI only, and
so is writing `metacello.lock` with `lock` and `update`. First choose where the baselines
come from:

```smalltalk
"Classes loaded in the image, as in the GUI. Commit the changes with Iceberg."
project := MPinImageProject on: BaselineOfMyProject.

"Or Tonel / FileTree files in a directory, as in the CLI."
project := MPinDirectoryProject on: '/path/to/my-project/src' asFileReference.
```

Then select one of these lines and Print it (Ctrl+P). Each does what the CLI command in
its comment does and prints the references the same way, without the CLI's summary line.
`lock` prints the lock script instead of writing it to a file:

```smalltalk
project check.                                "check"
project pinAll.                               "pin"
project outdated.                             "outdated"
project update.                               "update"
project updatePackage: 'NeoYAML'.             "update --package NeoYAML"
project updatePackage: 'NeoYAML' to: 'v0.1.4'.    "update --package NeoYAML@v0.1.4"
project lock.                                 "show the lock script"
project lock writeTo: 'metacello.lock.st' asFileReference.   "lock --output metacello.lock.st"
```

For example, `project outdated` prints:

```text
[outdated] BaselineOfDemo>>baseline: NeoYAML github://newapplesho/NeoYAML:67e83f6eaacc99557c8193b6169571da0a28e045/src
    v0.1.3 -> v0.1.5 (ee7e23c), v0.1.4 (9e4910f)
[up to date] BaselineOfDemo>>baseline: NeoJSON github://svenvc/NeoJSON:11e274dd96dc9636cab90929937b7cd09719de7c/repository
    master has no new commits
```

Inspect it (Ctrl+I) instead shows the references as objects (`occurrences`). The pin method
is called `pinAll` because `Object>>pin` already means something else in Pharo.

These ask GitHub each time, with `GITHUB_TOKEN` when it is set. To use another resolver,
send `project resolver: aResolver` first, or call `pinWith:`, `outdatedWith:`, `updateWith:`
and `lockWith:` directly.

`pinAll`, `update` and `updatePackage:` write immediately and there is no undo, so review
the change in Iceberg or with `git diff`. Like the GUI, the Playground is busy until GitHub
answers.

## Security

`metacello-pin` writes code that you will run, and some of it comes from GitHub and from
other projects' baselines. Review the lock file or script and the diffs from `pin` and `update`
before you evaluate or merge them: a pin records whatever the ref pointed to at that
moment. A pinned SHA gives you the same code every time; whether that code is safe is a
separate question.

`GITHUB_TOKEN` needs read access only and is sent to `api.github.com` and nowhere else.
Prefer the environment variable to `MPinGitHubResolver>>token:`, because a token set in
the image is saved with it.

To report a vulnerability, see [SECURITY.md](SECURITY.md).

## Documentation

- [docs/development.md](docs/development.md): local setup, debugging, CI
- [docs/architecture.md](docs/architecture.md): how the code is organized, with diagrams
- [docs/verification.md](docs/verification.md): what we checked by hand, and what we haven't
- [ROADMAP.md](ROADMAP.md): done and planned
- [CONTRIBUTING.md](CONTRIBUTING.md): reporting bugs and sending pull requests
- [SECURITY.md](SECURITY.md): reporting a vulnerability

## License

MIT. See [LICENSE](LICENSE).
