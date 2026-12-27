# Verification

Checks we ran by hand against real projects, and what we have not checked yet. The
automated tests are described in [architecture.md](architecture.md#tests).

None of these runs loaded third-party code into the image: `check`, `pin` and `lock` only
read baselines and call the GitHub API.

## pin: branches and tags become commit SHAs

### aws-sdk-smalltalk

We copied the `src/` directory of
[aws-sdk-smalltalk v2.1.0](https://github.com/newapplesho/aws-sdk-smalltalk/tree/v2.1.0)
(`d6f1586`) and, with `DIR=` pointing to the copy, ran `make check`, `make pin` and
`make check` again. From v2.1.1 on, aws-sdk-smalltalk pins these references itself, so
the results below are specific to v2.1.0. `BaselineOfAWS` gives NeoJSON no ref (Metacello
uses its default branch) and XMLParser the branch `master`.

| Step | Result |
|------|--------|
| `check` before | 2 unpinned, 1 unsupported (Cryptography, smalltalkhub), exit code 1 |
| `pin` | NeoJSON: `master` → `11e274dd96dc9636cab90929937b7cd09719de7c`<br>XMLParser: `master` → `26a888381174c154b02e908f27d9d5eead3d04ec` |
| `check` after | 3 references, none unpinned, exit code 0 |

`diff -r` against the original showed that only the two `repository:` strings changed;
Cryptography was untouched:

```smalltalk
with: [ spec repository: 'github://svenvc/NeoJSON:11e274dd96dc9636cab90929937b7cd09719de7c/repository' "master" ].
'github://pharo-contributions/XML-XMLParser:26a888381174c154b02e908f27d9d5eead3d04ec/src' "master" ].
```

The SHAs match `git ls-remote`:

```console
$ git ls-remote --symref https://github.com/svenvc/NeoJSON HEAD
ref: refs/heads/master	HEAD
11e274dd96dc9636cab90929937b7cd09719de7c	HEAD
$ git ls-remote https://github.com/pharo-contributions/XML-XMLParser refs/heads/master
26a888381174c154b02e908f27d9d5eead3d04ec	refs/heads/master
```

### Annotated tags

aws-sdk-smalltalk v2.1.0 has no tag references, so we wrote a minimal `BaselineOfMyProject` that
names `github://newapplesho/google-cloud-smalltalk:v0.0.5/src`. `pin` replaced the tag with
`2edbfd56553373665b2796ddc333b43e743f8c8e` and added the comment "v0.0.5":

```console
$ git ls-remote https://github.com/newapplesho/google-cloud-smalltalk 'refs/tags/v0.0.5*'
390c1d92c856499b83f71c55195aedf7b21654b0	refs/tags/v0.0.5
2edbfd56553373665b2796ddc333b43e743f8c8e	refs/tags/v0.0.5^{}
```

`v0.0.5` is an annotated tag, and `pin` writes the commit it points to (`^{}`) rather than
the SHA of the tag object.

## lock

- On aws-sdk-smalltalk v2.1.0, `lock` lists 5 baselines in load order NeoJSON,
  BitmapCharacterSet, OrderPreservingDictionary, XMLWriter, XMLParser, with XMLParser's
  dependencies before it.
- On Pharo 12.0, 13.1 and 14.0 we evaluated a two-step lock script with
  `CodeImporter evaluateFileNamed:` on local Tonel projects: the root requires Mid, Mid
  requires Leaf, and Mid asks for a different Leaf repository (B) than the locked one (A).
  The result was `Leaf=A Mid=true Root=true` (Leaf came from A, and Mid and the root were
  loaded); loading the root afterwards did not replace
  the locked Leaf. [architecture.md](architecture.md#lock) compares this with a script that
  only locks and with no lock at all.

## metacello.lock and load

On Pharo 12.0, 13.1, 14.0 and 15.0, against GitHub, with a small project that names
NeoJSON and XMLParser at `master`:

- `lock` wrote the same file, byte for byte, on all four versions, with 5 projects; a second
  `lock` changed nothing.
- After `update --package NeoJSON@9af34bbc47823c740605967c46bfa376a1b81014`, `load --locked`
  loaded NeoJSON from that commit and saved the image with the project in it.
- After `update` moved NeoJSON back to `master`, `load` in the same image stopped with
  `NeoJSON is already loaded from ...`.
- With the network blocked, `lock` failed and wrote no file.
- `load` also worked for a small project stored in FileTree.
- `load --baseline` followed a second baseline in the same directory. That one names NeoJSON
  at one commit for `#common` and at another for the running Pharo version; the second one
  was loaded.
- With NeoJSON already loaded from a local clone, `load` stopped.

On Pharo 14.0, resolving `github://twitter/bootstrap:v5.3.0/js`, the old name of a renamed
repository, answered a commit.

On Pharo 12.0 and 14.0:

- `load` of a project with a class whose superclass doesn't exist failed and named the class.
- With NeoJSON loaded from one commit and then locked by hand on another, `load` stopped,
  although Metacello's registry already named the new commit.

On all four versions, Metacello replaced the Microdown that comes with Pharo after a lock and
load of a newer commit.

## Platforms, packages and FileTree

On Pharo 13.1, against GitHub:

- On aws-sdk-smalltalk v2.1.0, `check` shows Cryptography as `(for #'pharo3.x')`, and
  `lock` lists it as
  `Skipped, for another platform: Cryptography, required by root (for #'pharo3.x')`
  instead of warning about its smalltalkhub repository. The 5 locked baselines and their
  SHAs did not change. `lock` gave the same result on Pharo 12.0, 14.0 and 15.0, whose
  platform attributes (such as `#'pharo15.x'`) do not include `#'pharo3.x'`.
- We also locked a baseline that names only `github://SeasideSt/Seaside:master/repository`.
  Seaside is stored in FileTree (`.filetree` says `noMethodMetaData`), and its `baseline:`
  just calls other methods such as `baselinecommon:`. `lock` listed the instance methods
  with the contents API, read them, and locked Seaside3, Grease (also in FileTree) and
  Parasol. It skipped 13 references for `#gemstone` and `#squeak` and warned about the
  package Cryptography (`github://pharo-contributions/Cryptography:0.3.2/source`), which
  Metacello cannot lock. The other 6 warnings are for references in Seaside's adaptors
  that `lock` does not support: smalltalkhub and `ss3.gemtalksystems.com` repositories,
  and a baseline named `Zinc WebSockets`, with a space.

We did not evaluate the Seaside lock script, so we have not checked that Seaside loads
from it.

## outdated and update

We ran the commands on Pharo 13.1 against GitHub, on a copy of
`scripts/screenshots/BaselineOfDemo.class.st`, which pins google-cloud-smalltalk at
`v0.0.5`, NeoYAML at `v0.1.3` and NeoJSON at `master`.

| Step | Result |
|------|--------|
| `outdated` | GoogleCloud: `v0.0.5 -> v0.0.8 (4fd9136), v0.0.7 (ba1babe), v0.0.6 (8ab235b)`<br>NeoYAML: `v0.1.3 -> v0.1.5 (ee7e23c), v0.1.4 (9e4910f)`<br>NeoJSON: `master has no new commits`<br>exit code 1 |
| `update --package NeoYAML@v0.1.4` | Only NeoYAML changed, to `9e4910f…` `"v0.1.4"`, exit code 0 |
| `update` | GoogleCloud to `v0.0.8`, NeoYAML to `v0.1.5`, exit code 0 |
| `outdated` again | All three up to date, exit code 0 |

`diff` showed that only the two `repository:` lines changed, and the SHAs match
`git ls-remote --tags`. For the annotated tag `v0.0.5`, the API answers the commit
it points to (`2edbfd5…`, the `^{}` line). That is the SHA `pin` wrote, so `outdated` does
not report it as a moved tag.

The GUI screenshots in the README come from the same baseline (`make screenshots`, Pharo
13.1, without a display). After Update with v0.1.4 chosen, the method in the image had
`"v0.1.4"` and the table still offered v0.1.5.

On Pharo 14.0, `update --package NeoYAML@v0.1.4` and `outdated` gave the same results
through Clap (`MPinClapCommand`).

Also on Pharo 13.1, we ran the snippets from the README's Playground section headless on
the same baseline loaded as a class: `occurrences`, `outdatedWith:`, `updateWith:` for
NeoYAML at v0.1.4 and then for everything, `lockWith:` and `writeTo:`. They gave the same
versions as the CLI, and the written script started with the same header.

On Pharo 14.0 we compiled the same baseline into the image as `BaselineOfDemo` and printed
the shortcuts against GitHub. `(MPinImageProject on: BaselineOfDemo) outdated` printed the
same lines as the CLI, with `v0.1.3 -> v0.1.5 (ee7e23c), v0.1.4 (9e4910f)` under NeoYAML.
`updatePackage: 'NeoYAML'` moved only NeoYAML, and `outdated` then printed
`v0.1.5 is the newest version` for it. The image was not saved.

We have not yet seen a tag actually move on GitHub; `MPinUpdateTest` covers that case with
a stub.

## Images

- We downloaded fresh images of Pharo 12.0, 13.1, 14.0 and 15.0. On each, all 87 tests
  pass, `make lint` reports 0 findings, and `metacello-pin help` and `check` work.
  On 14.0 and 15.0, reading the platform attributes for `lock` failed at first because
  `Smalltalk image metacelloPlatformAttributes` no longer exists there; `lock` now asks
  `MetacelloMCBaselineProject new platformAttributes`. On 15.0, Pharo first rejected
  `metacello-pin` as an unknown command because the baseline loaded the Clap command only
  for `#'pharo14.x'`; it now loads it for `#'pharo15.x'` too. Pharo 15 also deprecates
  `Smalltalk os environment`: when `MPinGitHubResolver>>token` ran, Pharo rewrote that
  method in the image. The method now uses `OSEnvironment current`.
- On 12.0, 13.1 and 14.0 we also ran the CLI on a copy of aws-sdk-smalltalk v2.1.0
  (`help`, an unknown command, `check` before and after `pin`, and `lock --output file`)
  and got the same exit codes on all three. On 15.0 we ran `help`, `check` and `lock`.
- In Pharo 14, every command line goes to Clap, and Pharo no longer calls
  `CommandLineHandler` subclasses. Before we added `MPinClapCommand`, the tests passed on
  14 but Pharo rejected `metacello-pin` as an unknown command. Clap also rejects
  `lock --output=file`, while `--output file` works on 12, 13 and 14.
- On 12.0, 13.1 and 14.0, without a display, we opened the GUI with
  `MPinPresenter new open`, selected a baseline and pressed Lock from code. Save... was
  disabled before Lock and enabled after it, and the label said the script was not saved.
  On all three, "Metacello Pin" is in the World menu under Library (`#Tools` in the code).
- On 13.1, without a display, we saved the window as images using a temporary baseline
  that names NeoYAML (branch `main`), google-cloud-smalltalk (tag `v0.0.5`) and a
  smalltalkhub project. Pin and Lock were disabled before a selection. After it, the
  status line said "2 unpinned, 1 unsupported"; after Pin, it said "2 pinned now,
  1 unsupported" and that only the image changed, and Pin was disabled again.
- On GitHub (PR #1), CI passed: the tests on Pharo 12, 13 and 14 with smalltalkCI, and
  `metacello-pin help` and `check` on Pharo 13 and 14.
- `make load` reports 0 errors and 0 warnings. Warnings matter here: a Tonel parse failure
  shows up only as a warning, leaving the method silently missing.
- `make load` used to keep the `BaselineOfMetacelloPin` already in the image, so a changed
  class comment in `src/` never reached it. `scripts/load-project.st` now calls `get`
  before `load`, and on 12, 13 and 14 the image then had the new comment.
- `make lint` reports 0 findings on 12, 13 and 14. A test class added to the image without
  a comment was reported, and the command exited with status 1. On 14 the rules
  also caught `MPinCommandLineHandler>>activate` sending `arguments`, which Pharo 14's
  `CommandLineHandler` no longer has; it now sends `commandLine arguments`.
- `metacello-pin check /nonexistent-dir` prints `not a directory: /nonexistent-dir` and
  exits with status 1 on 12, 13 and 14, instead of printing the `MPinError` with its stack
  trace as it used to.

## Test exit status

`make test` exits with status 1 when a test fails: with an always-failing test added to a
scratch image, `test --fail-on-failure` exited with 1. Without the option it exits with 0,
so a failing test would go unnoticed by anything that checks the exit status.

## Facts checked in other projects' sources

| Claim | Where it was checked |
|-------|----------------------|
| Zinc resends `Authorization` to another host on redirect; `followRedirects: false` stops it | Two local `ZnServer`s; covered by `MPinGitHubResolverTest` |
| Dependabot updates the `# vX.Y.Z` comment next to a SHA pin | dependabot-core `version_commenter.rb` |
| smalltalkCI `#testing : { #packages : [...] }` runs only those packages, while `#include` adds them to the packages that the load spec already tests (with `#include`, CI ran every test twice) | smalltalkCI README; CI run of PR #1 |
| smalltalkCI downloads a get.pharo.org script and runs it with `bash` | smalltalkCI `pharo/run.sh` |

## Not verified

- We have not evaluated a lock script for real GitHub projects.
- Nobody has used the GUI on screen, including the Save... file dialog.
