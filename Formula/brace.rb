class Brace < Formula
  desc "Cargo-style command-line front end for CMake projects"
  homepage "https://github.com/KrzysztofDomanski/brace"
  url "https://github.com/KrzysztofDomanski/brace/releases/download/v0.1.1/brace-0.1.1-Darwin-arm64.tar.gz"
  sha256 "d9d63ba8d6b69f4cc8f65b39e012f8944dc5a3c96c369d7cddcd1c6096655234"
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
      url "https://github.com/KrzysztofDomanski/brace/releases/download/v0.1.1/brace-0.1.1-Linux-x86_64.tar.gz"
      sha256 "ec9a7f94be56761e7d04454a0cbe92577b6582271ccf92b77dd79eb2f7bf57d1"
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
