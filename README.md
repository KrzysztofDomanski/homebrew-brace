# homebrew-brace

The Homebrew tap for [brace](https://github.com/KrzysztofDomanski/brace), a Cargo-style command-line front end for CMake projects.

## Install

```sh
brew install KrzysztofDomanski/brace/brace
```

This taps the repository and installs the release archive for your machine. Homebrew checks the archive against the formula's sha256, which is copied from the release's `SHA256SUMS`. Run `brace --version` to check the install.

Installing by the full name also tells Homebrew to trust this one formula. To install by the short name after tapping, trust the formula first:

```sh
brew tap KrzysztofDomanski/brace && brew trust --formula KrzysztofDomanski/brace/brace && brew install brace
```

## Upgrade

```sh
brew upgrade brace
```

## Uninstall

```sh
brew uninstall brace
brew untap KrzysztofDomanski/brace
```

## Supported platforms

| System | CPU | Notes |
|---|---|---|
| macOS | arm64 (Apple Silicon) | Needs macOS 13 (Ventura) or newer |
| Linux | x86_64 | Needs glibc 2.39 or newer |

On an Intel Mac, `brew install` stops before downloading anything and says the arm64 architecture is required. On Linux arm64 it says the same about x86_64. On macOS 12 or older, it stops and says the formula does not run on macOS versions older than Ventura. On those machines, [build brace from source](https://github.com/KrzysztofDomanski/brace#from-source). On Windows, install brace with [Scoop](https://github.com/KrzysztofDomanski/scoop-brace) or brace's `install.ps1`.

## How the formula is updated

`Formula/brace.rb` follows brace's GitHub releases. After a release is published, run brace's `scripts/update_packages.py` from a brace checkout, with this repository cloned next to it:

```sh
python scripts/update_packages.py --version X.Y.Z --tap ../homebrew-brace
```

It downloads the release's `SHA256SUMS` and rewrites the `url` and `sha256` lines for both archives (macOS arm64 and Linux x86_64). Nothing else in the file changes. It does not run git, so review the change with `git -C ../homebrew-brace diff`, then commit and push it.

Every push to `main` and every pull request runs `.github/workflows/tests.yml` on macOS. It first runs `.github/scripts/check-formula.sh`, then trusts the formula with `brew trust --formula` and runs `brew style`, `brew audit --strict`, `brew install` and `brew test`. The brew steps pass for a formula that downloads from any host with a matching hash, so the script checks what they do not:

- Both `url` lines point at the brace release named by the version, on github.com under `KrzysztofDomanski/brace`.
- Both `sha256` values match the release's `SHA256SUMS`, which it downloads.
- The version is the same as or newer than the one in the previous formula: the base branch for a pull request, the commit before for a push to `main`. Each part of the version is compared as a number. Only the first commit, or one whose parent has no formula, skips this.
- The rest of the formula is the same, line for line, as the template in the script. An added `system` call, `post_install` block or `resource` fails.
- The repository holds only the files listed in the script, and each has mode 100644: no symlinks and no executable files.

Any other change to the formula, such as a new macOS minimum after `MACOSX_DEPLOYMENT_TARGET` is raised in brace's `release.yml`, needs the same change to the template in the same commit. A pull request can also edit the script or the workflow, so read every change under `.github/` in full.

To run the check locally, from the root of this repository, after committing the change (the version is compared with the commit before `HEAD`):

```sh
sh .github/scripts/check-formula.sh            # downloads SHA256SUMS
sh .github/scripts/check-formula.sh SHA256SUMS # reads a local copy
```

## GitHub settings

Apply these by hand when the repository is published on GitHub.

1. Ruleset on `main` (Settings, Rules, Rulesets, target the default branch):
   - Restrict deletions.
   - Block force pushes, with only the owner on the bypass list.
   - Require a pull request before merging. Let the owner bypass this if `update_packages.py` changes are pushed straight to `main`.
   - Require the `formula` status check to pass, and turn on "Require branches to be up to date before merging".
   - Require linear history.
2. Pull requests (Settings, General):
   - Allow only squash merging. Turn off merge commits and rebase merging.
   - Turn on "Always suggest updating pull request branches".
   - Turn on "Automatically delete head branches", so `main` stays the only branch.
3. Actions (Settings, Actions, General):
   - Require approval to run fork pull request workflows for all outside contributors.
   - Set workflow permissions to "Read repository contents and packages permissions".
   - Leave "Allow GitHub Actions to create and approve pull requests" off.
   - If the option is offered, require actions to be pinned to a full-length commit SHA. The workflow already does this.
4. Security: turn on private vulnerability reporting.

Squash merging puts each pull request on `main` as one commit with the files the `formula` check tested, so `main` never holds a half-finished commit from inside a pull request that no check ran on.

## License

MIT; see [LICENSE](LICENSE).
