class Brace < Formula
  desc "Command-line front end for CMake projects"
  homepage "https://github.com/KrzysztofDomanski/brace"
  url "https://github.com/KrzysztofDomanski/brace/releases/download/v0.1.2/brace-0.1.2-Darwin-arm64.tar.gz"
  sha256 "34ae7a26bf3031bf285a3e77abd44e0331f8cba4a4ce14a5698c3a7e2802a4b2"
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
      url "https://github.com/KrzysztofDomanski/brace/releases/download/v0.1.2/brace-0.1.2-Linux-x86_64.tar.gz"
      sha256 "a94b97fd195248ee9130609d0b8fce3a06d46336b7da004fd81be47e3a903371"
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
