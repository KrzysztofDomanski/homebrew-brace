# homebrew-brace

Homebrew tap for [brace](https://github.com/KrzysztofDomanski/brace), a command-line front end for CMake projects.

## Use

```sh
brew install KrzysztofDomanski/brace/brace     # also trusts this formula
brew upgrade brace
brew uninstall brace && brew untap KrzysztofDomanski/brace
```

To install by the short name, trust the formula first: `brew tap KrzysztofDomanski/brace && brew trust --formula KrzysztofDomanski/brace/brace && brew install brace`. Homebrew checks the archive against the formula's sha256, copied from the release's `SHA256SUMS`. Check with `brace --version`.

| System | CPU | Needs |
|---|---|---|
| macOS | arm64 (Apple Silicon) | macOS 13 (Ventura) or newer |
| Linux | x86_64 | glibc 2.39 or newer |

On an Intel Mac, Linux arm64 or macOS 12 and older, `brew install` stops before downloading and says why; [build from source](https://github.com/KrzysztofDomanski/brace#from-source) instead. On Windows, use [Scoop](https://github.com/KrzysztofDomanski/scoop-brace) or brace's `install.ps1`.

## Updating the formula

After a brace release, from a brace checkout with this repo cloned next to it:

```sh
python scripts/update_packages.py --version X.Y.Z --tap ../homebrew-brace
```

It rewrites only the two `url` and `sha256` pairs (macOS arm64, Linux x86_64) in `Formula/brace.rb` from the release's `SHA256SUMS` and runs no git. Review with `git -C ../homebrew-brace diff`, then commit and push.

## CI

`.github/workflows/tests.yml` runs on macOS for pushes to `main` and pull requests: `.github/scripts/check-formula.sh`, then `brew trust --formula`, `brew style`, `brew audit --strict`, `brew install` and `brew test`. The script fails unless:

- both `url` lines point at the release the version names, under github.com/KrzysztofDomanski/brace, and both `sha256` values match its `SHA256SUMS`;
- the version is at least the previous formula's, compared part by part as numbers. "Previous" is the base branch for a pull request; for a push to `main` it is both the commit before and the commit `main` pointed to before the push, so a multi-commit push or a merge cannot end lower than `main` was. A first commit, a push that creates the branch, or a compared commit with no formula skips that comparison;
- every other line matches the script's template (so no added `system`, `post_install` or `resource`);
- the repo holds only the listed files, each mode 100644 (no symlinks or executables).

Other formula changes, such as a new macOS minimum after `MACOSX_DEPLOYMENT_TARGET` changes in brace's `release.yml`, need the template changed in the same commit. Pull requests can edit the script and workflow too, so read every `.github/` change in full.

Locally, after committing (it compares with the commit before `HEAD`; set `EVENT_NAME=push` and `PUSH_BEFORE_SHA=$(git rev-parse origin/main)` to also compare with `origin/main`):

```sh
sh .github/scripts/check-formula.sh            # downloads SHA256SUMS
sh .github/scripts/check-formula.sh SHA256SUMS # reads a local copy
```

## GitHub settings

Apply by hand when the repo is published:

- **Ruleset on `main`** (Settings, Rules, Rulesets, default branch): restrict deletions; block force pushes, owner-only bypass; require a pull request (owner may bypass for `update_packages.py` pushes); require the `formula` check with "Require branches to be up to date before merging"; require linear history.
- **Pull requests** (Settings, General): squash merging only, so `main` gets exactly the commit the check tested; turn on "Always suggest updating pull request branches" and "Automatically delete head branches".
- **Actions** (Settings, Actions, General): "Require approval for all external contributors"; workflow permissions "Read repository contents and packages permissions"; "Allow GitHub Actions to create and approve pull requests" off; if offered, require actions pinned to a full-length commit SHA.
- **Security:** private vulnerability reporting on.

## License

MIT; see [LICENSE](LICENSE).
