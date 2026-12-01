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

Every push to `main` and every pull request runs `.github/workflows/tests.yml` on macOS: `brew style`, `brew audit --strict`, `brew install` and `brew test`.

## License

MIT; see [LICENSE](LICENSE).
