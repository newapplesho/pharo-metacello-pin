# Development

Notes for working on `pharo-metacello-pin` itself.

## Local setup

```sh
make setup   # download Pharo 14 into pharo-local/
make load    # load src/ into the image
make test
make lint
make check DIR=../src
```

For another version, pass `PHARO_VERSION=120`, `130` or `150` to `make setup`. To keep
several versions side by side, give each its own directory, e.g.
`make setup PHARO_DIR=pharo-p150 PHARO_VERSION=150` and then
`make load test PHARO_DIR=pharo-p150`. Git ignores `pharo-local/` and `pharo-p*/`.

Watch for warnings from `make load`. A Tonel parse error only produces a warning, and the
method it was in is not loaded, with no error.

`make lint` runs the Renraku rules, Pharo's code-quality checks (the ones the System
Browser shows under the code), on every class of the project. Run `make load` first.
`scripts/lint.st` skips a few rules that don't fit this project, each with a reason, and
exits with status 1 on any other finding.

## Following the code in the debugger

Two scripts run the code on sample data without network access and without changing any
class in the image. Paste one into a Playground (`make ui`, then Ctrl+O, W), select all,
and Debug it (Ctrl+Shift+D) to step through, or Print it (Ctrl+P) to see the result. On
macOS, use Cmd instead of Ctrl.

- `scripts/walkthrough.st` scans, pins and locks one sample baseline. Its comments tell you
  where to step into `MPinScanner`, `MPinPinner` and `MPinLocker`.
- `scripts/walkthrough-lock.st` builds a small dependency tree and shows how `lock` walks
  it: dependencies of dependencies, a version conflict, a baseline it can't read, the load
  order, and a dependency needed only on GemStone.

## Screenshots

`make screenshots` retakes the GUI pictures in `docs/images/`. It runs
`scripts/screenshots.st` headless, which creates `BaselineOfDemo` from
`scripts/screenshots/BaselineOfDemo.class.st` (three public projects pinned at old
versions), presses Outdated and Update, and saves a PNG after each step. The versions
shown are whatever GitHub has on the day you run it. The image isn't saved afterwards.

## CI

`.github/workflows/ci.yml` has two jobs:

- `build` runs the tests with smalltalkCI (`.smalltalk.ston`) on Pharo 12, 13, 14 and 15.
- `cli` runs `make setup` and `make load`, then `metacello-pin help` and `make check` on
  this repository, on Pharo 13, 14 and 15, the same way users run them.

`make lint` is not part of CI; run it before you push. Locally, `make test` uses
`--fail-on-failure`; without it, a failing test would still exit with status 0.

Other settings in the workflow:

- Actions are pinned to commit SHAs with the version as a comment
  (`actions/checkout@3d3c42e5… # v7.0.1`). Dependabot updates both the SHA and the
  comment.
- The workflow sets `permissions: {}`, so its token has no permissions unless a job asks
  for them. Each job asks only for `contents: read`, and the checkout drops the token
  (`persist-credentials: false`).
- `make setup` downloads Pharo with `curl https://get.pharo.org/64/<version>+vm | bash`.
