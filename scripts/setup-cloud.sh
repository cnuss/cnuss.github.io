#!/usr/bin/env bash
set -euo pipefail

tool_root=/workspace/.cnuss-pages
ruby_prefix="$tool_root/ruby-3.3.14"
yaml_prefix="$tool_root/libyaml-0.2.5"
tunneld_bin="$tool_root/tunneld-0.1.120/tunneld"
mkdir -p "$tool_root"

if ! "$ruby_prefix/bin/ruby" -ropenssl -rpsych -rzlib -e 'abort unless RUBY_VERSION == "3.3.14"' 2>/dev/null; then
  build_dir=$(mktemp -d)
  trap 'rm -rf -- "$build_dir"' EXIT
  (
    cd "$build_dir"
    curl -fsSL --retry 2 https://github.com/yaml/libyaml/releases/download/0.2.5/yaml-0.2.5.tar.gz -o yaml.tar.gz
    curl -fsSL --retry 2 https://cache.ruby-lang.org/pub/ruby/3.3/ruby-3.3.14.tar.xz -o ruby.tar.xz
    sha256sum -c <<'CHECKSUMS'
c642ae9b75fee120b2d96c712538bd2cf283228d2337df2cf2988e3c02678ef4  yaml.tar.gz
e24ef6d97095a9c42bf8259a2de33a25aac8d92bb48fefdbdc81724b87784854  ruby.tar.xz
CHECKSUMS
    tar -xf yaml.tar.gz
    tar -xf ruby.tar.xz
    cd yaml-0.2.5
    ./configure --prefix="$yaml_prefix" --disable-shared CFLAGS=-fPIC
    make -j4
    make install
    cd ../ruby-3.3.14
    ./configure --prefix="$ruby_prefix" --disable-install-doc --with-libyaml-dir="$yaml_prefix"
    make -j4
    make install
  )
fi

if ! "$tunneld_bin" version 2>/dev/null | grep -qF 'tunneld v0.1.120 '; then
  case "$(uname -m)" in
    x86_64) tunneld_arch=x64 tunneld_sha=638da0b3825e53c1c4efcb1b020c1dd513ea846677fc9bf4fd2b426a0aa60e8d ;;
    aarch64|arm64) tunneld_arch=arm64 tunneld_sha=b225788433e037d57343bdb1fea44150ca0afeab017ff95b28efdd20aa921d7f ;;
    *) echo "unsupported arch: $(uname -m)" >&2; exit 1 ;;
  esac
  mkdir -p "${tunneld_bin%/*}"
  curl -fsSL --retry 2 "https://github.com/tunneld-it/tunneld/releases/download/v0.1.120/tunneld-linux-$tunneld_arch" -o "$tunneld_bin.tmp"
  echo "$tunneld_sha  $tunneld_bin.tmp" | sha256sum -c
  chmod +x "$tunneld_bin.tmp"
  mv "$tunneld_bin.tmp" "$tunneld_bin"
fi

"$tunneld_bin" -d
export PATH="$ruby_prefix/bin:$PATH"
ruby -ropenssl -rpsych -rzlib -e 'abort unless RUBY_VERSION == "3.3.14"'
export BUNDLE_GEMFILE="$tool_root/Gemfile"
export BUNDLE_PATH="$tool_root/gems"
export BUNDLE_JOBS=4
export BUNDLE_USER_HOME="$tool_root/bundler"
export MAKEFLAGS=-j4
if [[ ! -e "$BUNDLE_GEMFILE" ]]; then
  cat > "$BUNDLE_GEMFILE" <<'GEMFILE'
source "https://www.rubygems.org"
gem "github-pages", "233", group: :jekyll_plugins
GEMFILE
fi
if [[ -f "$BUNDLE_GEMFILE.lock" ]]; then
  export BUNDLE_FROZEN=true
fi

bundle check || bundle install
