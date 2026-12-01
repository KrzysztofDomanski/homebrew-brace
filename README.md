# homebrew-brace

The Homebrew tap for [brace](https://github.com/KrzysztofDomanski/brace), a Cargo-style command-line front end for CMake projects.

## Install

```sh
brew install KrzysztofDomanski/brace/brace
```

This taps the repository and installs the release archive for your machine. Homebrew checks the archive against the formula's sha256, which is copied from the release's `SHA256SUMS`. Run `brace --version` to check the install.

## Upgrade

```sh
brew upgrade brace
```

## Uninstall

```sh
brew uninstall brace
brew untap KrzysztofDomanski/brace
```

## Supported machines

| System | CPU | Notes |
|---|---|---|
| macOS | arm64 (Apple Silicon) | Built on GitHub's `macos-latest` runner with no minimum macOS version set, so older macOS versions may not run it |
| Linux | x86_64 | Needs glibc 2.39 or newer |

On an Intel Mac or on Linux arm64, `brew install` stops before downloading anything, with Homebrew's message that the arm64 (or x86_64) architecture is required. On those machines, [build brace from source](https://github.com/KrzysztofDomanski/brace#from-source). On Windows, install brace with [Scoop](https://github.com/KrzysztofDomanski/scoop-brace) or brace's `install.ps1`.

## How the formula is updated

`Formula/brace.rb` follows brace's GitHub releases. After a release is published, run brace's `scripts/update_packages.py` from a brace checkout, with this repository cloned next to it:

```sh
python scripts/update_packages.py --version X.Y.Z --tap ../homebrew-brace
```

It downloads the release's `SHA256SUMS` and rewrites the two `url` and `sha256` lines; nothing else in the file changes. It does not run git, so review the change with `git -C ../homebrew-brace diff`, then commit and push it.

Every push and pull request runs `.github/workflows/tests.yml` on macOS: `brew style`, `brew audit --strict`, `brew install` and `brew test`.

## License

MIT; see [LICENSE](LICENSE).
