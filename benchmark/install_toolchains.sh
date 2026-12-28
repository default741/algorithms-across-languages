#!/usr/bin/env bash
# Install the pinned toolchains into ~/algorithms-toolchains (or $TOOLCHAINS).
#
# Needs these Ubuntu packages first (see README.md):
#   build-essential clang pkg-config unzip libpcre2-dev libgc-dev libevent-dev
#   zlib1g-dev libssl-dev libyaml-dev libffi-dev rustc openjdk-25-jdk-headless python3-venv
#
# Every download is checked against the SHA-256 value published by its project.
# Usage: install_toolchains.sh [zig|nim|crystal|odin|v|ruby ...]   (default: all)
set -euo pipefail

ROOT="${TOOLCHAINS:-$HOME/algorithms-toolchains}"
mkdir -p "$ROOT/downloads"

# fetch NAME URL SHA256: download once, verify, and print the file's path.
fetch() {
    local file="$ROOT/downloads/${2##*/}"
    [ -f "$file" ] || curl -fsSL --retry 3 -o "$file.part" "$2"
    [ -f "$file" ] || mv "$file.part" "$file"
    echo "$3  $file" | sha256sum --check --quiet || {
        echo "$1: checksum does not match, removing the file" >&2
        rm -f "$file"
        return 1
    }
    echo "$file"
}

# unpack NAME ARCHIVE [LEVELS]: replace $ROOT/NAME with the archive, minus its outer folders.
unpack() {
    rm -rf "${ROOT:?}/$1"
    mkdir -p "$ROOT/$1"
    case "$2" in
        *.zip) python3 -m zipfile -e "$2" "$ROOT/$1.tmp" && mv "$ROOT/$1.tmp"/*/* "$ROOT/$1/" && rm -rf "$ROOT/$1.tmp" ;;
        *) tar -xf "$2" -C "$ROOT/$1" --strip-components="${3:-1}" ;;
    esac
}

install_zig() {
    unpack zig "$(fetch zig https://ziglang.org/download/0.17.1/zig-x86_64-linux-0.17.1.tar.xz \
        3581863e3cbcfd0fce0efc682ce7e9e93da96668a977791d356a26d2a7e9b17a)"
}

install_nim() {
    unpack nim "$(fetch nim https://nim-lang.org/download/nim-2.4.4-linux_x64.tar.xz \
        8b6b8f7c633d2dd90051dbf22ab3b7cbac24a59d33dcf9a6426dceac2ac4ecd2)"
}

install_crystal() {
    unpack crystal "$(fetch crystal https://github.com/crystal-lang/crystal/releases/download/1.22.3/crystal-1.22.3-1-linux-x86_64-bundled.tar.gz \
        140302ecb6316b6202895caf3a4764810a0d60b0ca2d81c8156891171dc2ff60)" 2
}

install_odin() {
    unpack odin "$(fetch odin https://github.com/odin-lang/Odin/releases/download/dev-2026-12a/odin-linux-amd64-dev-2026-12a-christmas.tar.gz \
        891edd28dd430925b1d22de0d73e731eb9a74d049bf16ee50244e970b94c00c3)"
}

install_v() {
    unpack v "$(fetch v https://github.com/vlang/v/releases/download/0.5.3/v_linux.zip \
        e4af4b5a14bba7c070e1a0fdf504b28e96ed9a040a7c6ffdbe7d4c9fed7501e7)"
    # Python's zip extraction does not restore the executable bits.
    chmod +x "$ROOT/v/v"
    find "$ROOT/v/thirdparty/tcc" -name '*.exe' -exec chmod +x {} + 2>/dev/null || true
}

install_ruby() {
    local source="$ROOT/ruby-source"
    unpack ruby-source "$(fetch ruby https://cache.ruby-lang.org/pub/ruby/4.0/ruby-4.0.10.tar.gz \
        b53eef3371fa5d3e3b74340edcd015f06d5d8853968d4e539a5264fce41ed9f1)"
    rm -rf "$ROOT/ruby"
    (cd "$source" && ./configure --prefix="$ROOT/ruby" --enable-yjit --disable-install-doc &&
        make -j"$(nproc)" && make install) >"$ROOT/ruby-build.log" 2>&1 || {
        echo "ruby: build failed, see $ROOT/ruby-build.log" >&2
        return 1
    }
    rm -rf "$source"
}

tools=("$@")
[ ${#tools[@]} -gt 0 ] || tools=(zig nim crystal odin v ruby)
declare -A jobs
for tool in "${tools[@]}"; do
    "install_$tool" &
    jobs[$tool]=$!
done
status=0
for tool in "${!jobs[@]}"; do
    if wait "${jobs[$tool]}"; then echo "$tool: installed"; else echo "$tool: FAILED"; status=1; fi
done
exit $status
