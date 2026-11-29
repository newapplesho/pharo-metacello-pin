# Contributing

Bug reports and pull requests are both appreciated. Please don't report security problems
in public; [SECURITY.md](SECURITY.md) explains how to send them privately.

## Reporting a bug

Tell us the Pharo version, what you ran (or clicked), what you expected, and what happened.
If a baseline triggers the problem, include the `spec ... repository:` lines from it.

For bigger changes, such as a new command or support for another kind of repository, open
an issue first so we can agree on the approach. [ROADMAP.md](ROADMAP.md) has the list of
planned work.

## Sending a pull request

Setup is described in [docs/development.md](docs/development.md):

```sh
make setup        # Pharo 14; add PHARO_VERSION=120, 130 or 150 for another version
make load test lint
make check DIR=../src
```

Before opening the pull request, check that:

- `make load` shows no warnings (a Tonel parse error only shows up as a warning) and
  `make test` and `make lint` pass. CI runs the tests on Pharo 12 to 15; if your change touches
  something that differs between versions, try a second one locally.
- New behaviour comes with a test in `src/MetacelloPin-Tests`. Tests don't talk to GitHub;
  use `MPinStubResolver` and `MPinTestFixtures`.
- Anything from outside (API answers, remote baselines, directory listings) is treated as
  untrusted: parse it, never evaluate it, validate names and SHAs before they reach a URL
  or generated code, and write comments through `MPinOccurrence class>>commentFor:`. Add a
  test to `MPinSecurityTest` when you change this.
- The docs match the change: the README for users, [docs/architecture.md](docs/architecture.md)
  for the design, ROADMAP.md, and [docs/verification.md](docs/verification.md) if you
  tried it against real projects.

Code is kept in Tonel. Give every class a comment, keep methods small, and use public
projects in examples.

## License

Contributions are licensed under the project's [MIT License](LICENSE).
