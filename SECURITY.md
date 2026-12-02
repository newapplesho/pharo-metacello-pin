# Security policy

`metacello-pin` rewrites baselines and generates lock scripts that people evaluate in
Pharo. If a remote repository or an API answer can get code into either of them, or make
the tool send `GITHUB_TOKEN` somewhere other than GitHub's API, that is a security bug.

## Reporting a vulnerability

Please don't open a public issue or pull request. Use **Report a vulnerability** on the
[Security tab](https://github.com/newapplesho/pharo-metacello-pin/security) instead, and
include:

- what an attacker controls (a branch or tag name, a remote baseline, an API answer, ...),
- what happens as a result,
- the Pharo version and a baseline or steps that reproduce it.

You'll get a reply once the report has been read. After a fix is released, the report can
be made public, with credit if you'd like.

## Supported versions

Fixes go to `main`; there are no release branches.

Problems in Pharo, Metacello, Iceberg or GitHub themselves belong with those projects.
