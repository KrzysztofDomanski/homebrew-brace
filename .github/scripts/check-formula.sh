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
# that file instead, so the check can be tried without network access. The
# version is compared with the formula in the commit before HEAD, so commit a
# change before checking it locally. With EVENT_NAME=push it is also compared
# with the formula in PUSH_BEFORE_SHA, as tests.yml sets them for a push.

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
  desc "Command-line front end for CMake projects"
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

    urls=$(urls_in <"$FORMULA")
    darwin_url=$(printf '%s\n' "$urls" | sed -n 1p)
    linux_url=$(printf '%s\n' "$urls" | sed -n 2p)
    [ -n "$darwin_url" ] || fail "$FORMULA has no line of the form: url \"...\""

    # The version is checked before it goes into any URL.
    version=$(version_in_url "$darwin_url")
    is_release_version "$version" ||
        fail "cannot read a version such as 0.1.1 from the first url, '$darwin_url'"
    check_not_downgraded "$version"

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

    # Nothing here needs to be executable: CI runs this script with sh. A
    # symlink (mode 120000) would make brew read whatever file it points at,
    # and an executable bit is a change no reviewer looks for, so every file
    # must be a plain 100644 file.
    entries=$(git ls-files -s) || fail "git ls-files -s failed; its output above says why"
    other_modes=$(printf '%s\n' "$entries" | awk '$1 != "100644"')
    [ -z "$other_modes" ] || fail "every tracked file must have mode 100644, a plain file that is not executable; these do not:
$other_modes"
}

# A formula for an older official release passes every other check, so a pull
# request could move users back to a release with a known bug while the version
# line is the only change a reviewer sees. The version must be at least the one
# in the previous formula. For a pull request that is the base branch, which
# GitHub makes the first parent of the merge commit it checks out. For a push to
# main it is both the commit before HEAD and the commit main pointed to before
# the push, so a push of several commits, or a merge whose first parent is old,
# cannot end lower than main was. Only a commit with no parent, a push that
# creates the branch, or a compared commit with no formula, has nothing to
# compare with; any other failure to read a previous version fails the check. A
# deliberate downgrade means editing this rule in the same pull request, where a
# reviewer sees it.
check_not_downgraded() {
    head_commit=$(git cat-file commit HEAD) || fail "cannot read the HEAD commit; the git output above says why"
    # The commit object is read directly because a shallow clone hides the
    # parents of its oldest commit from git rev-list. Only the header, up to
    # the first empty line, counts, so a "parent" line in the message does not.
    parent=$(printf '%s\n' "$head_commit" | sed -n '/^$/q; s/^parent //p' | sed -n 1p)
    if [ -z "$parent" ]; then
        printf 'HEAD is the first commit, so there is no earlier version to compare %s with\n' "$1"
    else
        check_not_lower_than "$1" "$parent" "the previous commit"
    fi
    if [ "${EVENT_NAME:-}" = push ]; then
        check_not_lower_than_push_base "$1"
    fi
}

# PUSH_BEFORE_SHA is the commit main pointed to before the push. It is empty,
# or all zeros, for a push that creates the branch.
check_not_lower_than_push_base() {
    before=${PUSH_BEFORE_SHA:-}
    if [ -z "$before" ] || [ "$before" = 0000000000000000000000000000000000000000 ]; then
        printf 'this push creates the branch, so only the previous commit is compared with %s\n' "$1"
        return
    fi
    # The length check stops a value of several lines, which grep -x would
    # match line by line.
    { [ ${#before} -eq 40 ] && printf '%s\n' "$before" | grep -Eqx '[0-9a-f]{40}'; } ||
        fail "PUSH_BEFORE_SHA is '$before', expected a commit SHA of 40 lower-case hex digits"
    check_not_lower_than "$1" "$before" "main before this push, commit"
}

# Fails if version $1 is lower than the formula's in commit $2, which $3 names
# in messages. Passes if that commit has no formula.
check_not_lower_than() {
    git cat-file -e "$2^{commit}" 2>/dev/null ||
        fail "$3 $2 is not in this clone, so the version cannot be compared with it; fetch it (fetch-depth: 0 in the workflow)"
    listed=$(git ls-tree --name-only "$2" -- "$FORMULA") ||
        fail "cannot list the files of $3 $2; the git output above says why"
    if [ -z "$listed" ]; then
        printf '%s %s has no %s, so there is no earlier version to compare %s with\n' "$3" "$2" "$FORMULA" "$1"
        return
    fi

    previous_formula=$(git show "$2:$FORMULA") ||
        fail "cannot read $FORMULA from $3 $2; the git output above says why"
    previous=$(version_in_url "$(printf '%s\n' "$previous_formula" | urls_in | sed -n 1p)")
    is_release_version "$previous" ||
        fail "cannot read the version of $FORMULA in $3 $2, so it cannot be compared with $1"
    if version_lower "$1" "$previous"; then
        fail "$FORMULA goes from brace $previous in $3 $2 back to $1; the version must be $previous or newer"
    fi
}

urls_in() {
    sed -n 's/^ *url "\(.*\)"$/\1/p'
}

version_in_url() {
    printf '%s\n' "$1" | sed -n 's|^.*/brace-\(.*\)-Darwin-arm64\.tar\.gz$|\1|p'
}

# The same rule as VERSION_PATTERN in brace's scripts/release_assets.py.
is_release_version() {
    printf '%s\n' "$1" | grep -Eqx '[0-9]+\.[0-9]+\.[0-9]+'
}

# Succeeds when release version $1 is lower than $2. Each part is compared as
# a number, so 0.10.0 is newer than 0.9.0. Comparing by length once leading
# zeros are dropped, then byte by byte, stays exact for numbers of any size.
version_lower() {
    awk -v a="$1" -v b="$2" 'BEGIN {
        split(a, x, "."); split(b, y, ".")
        for (i = 1; i <= 3; i++) {
            p = x[i] ""; q = y[i] ""
            sub(/^0+/, "", p); sub(/^0+/, "", q)
            if (length(p) != length(q)) exit !(length(p) < length(q))
            if (p != q) exit !(p < q)
        }
        exit 1
    }'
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
    '') fail "SHA256SUMS has no valid SHA-256 digest for $2" ;;
    *"
"*) fail "SHA256SUMS lists $2 more than once" ;;
    esac
    printf '%s\n' "$digests"
}

main "$@"
