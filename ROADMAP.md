# Roadmap

Checked items are covered by tests in `src/MetacelloPin-Tests` or were tried by hand
([docs/verification.md](docs/verification.md)).

## Core
- [x] Parse repository descriptions like `github://owner/project:ref/path` (`MPinReference`),
      rejecting characters outside `[A-Za-z0-9._-]`.
- [x] Treat everything from the network as untrusted (`MPinSecurityTest`).
- [x] Find each `spec repository: '...'` by parsing the method with `RBParser`, and take
      the project name from the enclosing `spec baseline: 'Name' with: [ ... ]`
      (`MPinScanner`).
- [x] Count a reference as pinned when its ref is a full 40-character commit SHA.
- [x] Resolve a branch, a tag or the default branch to a commit through the GitHub REST
      API, with `GITHUB_TOKEN` if set (`MPinGitHubResolver`).
- [x] Replace just the string and keep the old ref as a comment
      (`'github://o/p:<sha>/src' "v1.2.0"`). Pinning twice changes nothing (`MPinPinner`).

## pin
- [x] Tonel files: every `BaselineOf*.class.st` under a directory (`MPinDirectoryProject`).
- [x] FileTree files: every instance method of a `BaselineOf*.class` directory, keeping the
      protocol line.
- [x] Classes in the image, recompiled in their protocol (`MPinImageProject`).

## lock
- [x] Walk the dependency tree breadth-first, reading each dependency's baseline at its
      pinned SHA (`MPinLocker`).
- [x] FileTree dependencies, with all their baseline methods (tried on Seaside).
- [x] Skip references for other platforms and list them in the script.
- [x] Follow the project's own baselines: one that requires another, or inherits from it.
- [x] One `metacello.lock` for several Pharo versions (`MPinLockPlan`).
- [x] When two baselines want different SHAs of a project, keep the one closest to the root
      and warn about the other.
- [x] Lock everything first, then load, dependencies first (`MPinLockfile`).

## load
- [x] `metacello.lock` (`MPinLockfile>>ston`, `MPinLockfileReader`): locking again keeps the
      commits, and `--locked` fails when the file is out of date.
- [x] One lock file per project in a repository with several (`--lockfile`).
- [x] `load`: lock, load the project at the locked commits, save the image (`MPinLoader`).
- [x] `update [--package Name[@ref]]` moves the commits in `metacello.lock`.
- [ ] Choose the groups that `load` loads.
- [ ] `outdated` for `metacello.lock`.
- [ ] `metacello.lock` in the GUI.

## Interfaces
- [x] CLI (`MPinCommand`; `MPinCommandLineHandler` on Pharo 12/13, `MPinClapCommand` on
      14/15).
- [x] GUI (`MPinPresenter`, World menu > Library > Metacello Pin).
- [x] Playground, through `MPinProject`.
- [x] Pharo 12.0, 13.1, 14.0 and 15.0, tested in CI.

## Repository kinds
- [ ] `gitlab://` and `bitbucket://` (parsed, but reported as `unsupported`).

## Spec forms
- [x] `spec package: 'X' with: [ spec repository: ... ]`. `lock` warns when one isn't
      pinned, since Metacello can't lock packages.
- [x] Platform blocks (`spec for: #gemstone do: [...]`).
- [ ] `lock --platform`, to lock for a different Pharo version than the one running it.
- [ ] `spec project: 'X' with: [ spec className: 'ConfigurationOfX'; ... ]`.
- [ ] Specs that a dependency's baseline inherits from a superclass.

## lock: remote baselines
- [ ] Dependencies in private repositories. `lock` can resolve their SHAs with a token but
      can't download their baselines, so it stops there with a warning.
- [ ] Lock only what the groups loaded by the root need. Today every named project is
      considered, which on Seaside means warnings about adaptors Pharo never loads.
- [ ] Find a dependency's source directory from its `.properties` or `.project` file.
- [ ] Other ways to settle conflicting SHAs: prefer the newest, or fail (`--strict`).

## Keeping pins up to date
- [x] `outdated`: newer version tags (`MPinVersion`) or new commits on a branch.
- [x] `update [--package Name[@ref]]` (`MPinUpdater`).
- [x] Warn about a pinned tag that moved, and only follow it on request.
- [x] Outdated and Update in the GUI.
- [ ] Update policies, such as staying on the same major version.
- [ ] Offer pre-release tags (`v1.0.0-rc1`) in `outdated`.
- [ ] A scheduled GitHub Actions workflow that runs `outdated`, or runs `update` and opens
      a pull request.

## Pinning
- [ ] Use the matching tag as the comment when pinning a branch or an existing SHA.
- [ ] Short SHAs (`:abc1234`): accept them as pinned, or expand them.
- [ ] A dry run (`pin --diff`).

## Lock file
- [ ] Load only what the root needs; the script loads each dependency's default group
      even when the baseline uses `loads:`.

## GUI
- [ ] Talk to GitHub in the background with progress; the window freezes until it's done.
- [ ] Pin only the selected rows.
- [ ] Save the lock script into the baseline's Iceberg repository.
- [x] README screenshots (`make screenshots`).
- [ ] Preview changes before recompiling.

## Project
- [ ] A reusable GitHub Action, so other projects can run `metacello-pin check` without a
      Makefile.
