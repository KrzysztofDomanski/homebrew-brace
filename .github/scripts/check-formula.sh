#!/bin/sh
# Fails unless Formula/brace.rb is exactly the formula that brace's
# scripts/update_packages.py writes for an official brace release.
#
# brew style, audit, install and test all pass for a formula that downloads
# from another host, as long as its sha256 matches that file. A formula is
# also Ruby that brew runs on the user's machine, so an added `system` call or
# `post_install` block runs any command. This check runs before those steps
# in .github/workflows/tests.yml and closes both gaps.
#
# Usage, from the root of a tap checkout:
#   sh .github/scripts/check-formula.sh [SHA256SUMS]
# Without an argument it downloads the release's SHA256SUMS. With one it reads
# that file instead, so the check can be tried without network access.

set -eu
# Byte-wise matching, so [0-9] and [0-9a-f] match ASCII characters only.
LC_ALL=C
export LC_ALL

FORMULA=Formula/brace.rb
RELEASES=https://github.com/KrzysztofDomanski/brace/releases/download

# brew reads more of a tap than Formula/: cmd/ adds brew commands,
# tap_migrations.json can move users to another tap, and Casks/ and Aliases/
# add more installs. Any file not on this list fails, so none of those can
# be added without editing this script.
EXPECTED_FILES='.gitattributes
.github/scripts/check-formula.sh
.github/workflows/tests.yml
Formula/brace.rb
LICENSE
README.md'

# The formula update_packages.py writes, with @VERSION@, @DARWIN_SHA256@ and
# @LINUX_SHA256@ standing for the only values a release changes. Every other
# line is fixed, so an added `system`, `post_install`, `resource` or `url`
# line fails, and so does a changed `desc` or a removed `depends_on`. A change
# to the formula's text, such as a new macOS minimum, has to be made here in
# the same commit.
TEMPLATE=$(cat <<'EOF'
class Brace < Formula
  desc "Cargo-style command-line front end for CMake projects"
  homepage "https://github.com/KrzysztofDomanski/brace"
  url "https://github.com/KrzysztofDomanski/brace/releases/download/v@VERSION@/brace-@VERSION@-Darwin-arm64.tar.gz"
  sha256 "@DARWIN_SHA256@"
  license "MIT"

  # brace has one build per OS. `depends_on arch:` stops any other CPU with
  # Homebrew's "architecture is required" message before anything is downloaded.
  on_macos do
    depends_on arch: :arm64
    # The release is built with macOS 13 as its minimum, so older Macs get
    # Homebrew's version message instead of a binary that will not start.
    depends_on macos: :ventura
  end

  on_linux do
    depends_on arch: :x86_64

    # brew style refuses `url` directly inside `on_linux`; one level deeper is allowed.
    on_intel do
      url "https://github.com/KrzysztofDomanski/brace/releases/download/v@VERSION@/brace-@VERSION@-Linux-x86_64.tar.gz"
      sha256 "@LINUX_SHA256@"
    end
  end

  def install
    bin.install "bin/brace"
    doc.install "share/doc/brace/README.md"
  end

  test do
    assert_equal "brace #{version}", shell_output("#{bin}/brace --version").strip
  end
end
EOF
)

fail() {
    printf 'error: %s\n' "$*" >&2
    exit 1
}

main() {
    [ $# -le 1 ] || fail "expected at most one argument, a local SHA256SUMS file"
    [ -f "$FORMULA" ] || fail "$FORMULA not found; run this from the root of the tap checkout"
    check_tracked_files

    urls=$(sed -n 's/^ *url "\(.*\)"$/\1/p' "$FORMULA")
    darwin_url=$(printf '%s\n' "$urls" | sed -n 1p)
    linux_url=$(printf '%s\n' "$urls" | sed -n 2p)
    [ -n "$darwin_url" ] || fail "$FORMULA has no line of the form: url \"...\""

    # The version is checked before it goes into any URL, with the same rule
    # as VERSION_PATTERN in brace's scripts/release_assets.py.
    version=$(printf '%s\n' "$darwin_url" | sed -n 's|^.*/brace-\(.*\)-Darwin-arm64\.tar\.gz$|\1|p')
    printf '%s\n' "$version" | grep -Eqx '[0-9]+\.[0-9]+\.[0-9]+' ||
        fail "cannot read a version such as 0.1.1 from the first url, '$darwin_url'"

    # The download host and owner are fixed here, not read from the formula,
    # so a url that points anywhere else fails.
    darwin_name="brace-$version-Darwin-arm64.tar.gz"
    linux_name="brace-$version-Linux-x86_64.tar.gz"
    check_url "first" "$darwin_url" "$RELEASES/v$version/$darwin_name"
    check_url "second" "$linux_url" "$RELEASES/v$version/$linux_name"

    work=$(mktemp -d)
    trap 'rm -rf "$work"' EXIT
    if [ $# -eq 1 ]; then
        sums=$1
    else
        sums="$work/SHA256SUMS"
        download_sums "$RELEASES/v$version/SHA256SUMS" "$sums"
    fi

    # The hashes come from the release itself, so a hash that matches some
    # other file fails even if the url looks right.
    hashes=$(sed -n 's/^ *sha256 "\(.*\)"$/\1/p' "$FORMULA")
    darwin_sha256=$(release_digest "$sums" "$darwin_name") || exit 1
    linux_sha256=$(release_digest "$sums" "$linux_name") || exit 1
    check_hash "first" "$(printf '%s\n' "$hashes" | sed -n 1p)" "$darwin_sha256" "$darwin_name"
    check_hash "second" "$(printf '%s\n' "$hashes" | sed -n 2p)" "$linux_sha256" "$linux_name"

    # The substituted values are digits, dots and hex, so sed reads them as
    # plain text.
    expected="$work/brace.rb"
    printf '%s\n' "$TEMPLATE" |
        sed -e "s/@VERSION@/$version/g" \
            -e "s/@DARWIN_SHA256@/$darwin_sha256/" \
            -e "s/@LINUX_SHA256@/$linux_sha256/" >"$expected"
    if ! diff -u "$expected" "$FORMULA"; then
        fail "$FORMULA differs from the official formula for $version (see the diff above: - marks the official lines, + the formula's); only update_packages.py may change it, and only its version and hashes"
    fi
    printf '%s matches the official formula for brace %s\n' "$FORMULA" "$version"
}

check_tracked_files() {
    tracked=$(git ls-files) || fail "git ls-files failed; its output above says why"
    if [ "$tracked" != "$EXPECTED_FILES" ]; then
        fail "the tracked files are:
$tracked
expected exactly:
$EXPECTED_FILES"
    fi
}

check_url() {
    [ "$2" = "$3" ] || fail "the $1 url in $FORMULA is '$2', expected '$3'"
}

check_hash() {
    [ "$2" = "$3" ] || fail "the $1 sha256 in $FORMULA is '$2', but the release's SHA256SUMS gives '$3' for $4"
}

download_sums() {
    # -q skips ~/.curlrc. https only, redirects included, with TLS 1.2 or newer.
    curl -q --proto '=https' --proto-redir '=https' --tlsv1.2 --fail --silent --show-error \
        --location --retry 3 --max-filesize 65536 --output "$2" "$1" ||
        fail "could not download $1; is that release published?"
}

# Prints the digest SHA256SUMS lists for one file. Only lines in sha256sum's
# format count: 64 lower-case hex digits and the file name.
release_digest() {
    digests=$(awk -v name="$2" \
        'NF == 2 && $2 == name && length($1) == 64 && $1 ~ /^[0-9a-f]+$/ { print $1 }' "$1") ||
        fail "could not read $1"
    case $digests in
    '') fail "SHA256SUMS has no sha256 line for $2" ;;
    *"
"*) fail "SHA256SUMS lists $2 more than once" ;;
    esac
    printf '%s\n' "$digests"
}

main "$@"
