class Brace < Formula
  desc "Cargo-style command-line front end for CMake projects"
  homepage "https://github.com/KrzysztofDomanski/brace"
  url "https://github.com/KrzysztofDomanski/brace/releases/download/v0.1.0/brace-0.1.0-Darwin-arm64.tar.gz"
  sha256 "7fd14b56e77f97894a14eb645c3d0d19f7844c528a53b31dbafe24ec8df0bae5"
  license "MIT"

  # brace has one build per OS. `depends_on arch:` stops any other CPU with
  # Homebrew's "architecture is required" message before anything is downloaded.
  on_macos do
    depends_on arch: :arm64
  end

  on_linux do
    depends_on arch: :x86_64

    # brew style refuses `url` directly inside `on_linux`; one level deeper is allowed.
    on_intel do
      url "https://github.com/KrzysztofDomanski/brace/releases/download/v0.1.0/brace-0.1.0-Linux-x86_64.tar.gz"
      sha256 "91748559fa80e51359b8c8737654b00f3e1c2fc6ca0d2e79c3d75e419c29b068"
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
