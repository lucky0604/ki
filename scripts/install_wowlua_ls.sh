#!/bin/sh
set -eu

repo_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
lock_file="${repo_root}/tools/wowlua-ls.lock"
install_dir="${repo_root}/tools/bin"
binary="${install_dir}/wowlua_ls"

read_lock() {
    key=$1
    value=$(sed -n "s/^${key}=//p" "$lock_file")
    if [ -z "$value" ]; then
        echo "missing ${key} in ${lock_file}" >&2
        exit 2
    fi
    printf '%s' "$value"
}

version=$(read_lock version)
os=$(uname -s)
arch=$(uname -m)

case "${os}_${arch}" in
    Darwin_arm64)
        platform=darwin_arm64
        ;;
    Darwin_x86_64)
        platform=darwin_x86_64
        ;;
    Linux_x86_64)
        platform=linux_x86_64
        ;;
    *)
        echo "unsupported wowlua-ls platform: ${os}/${arch}" >&2
        exit 2
        ;;
esac

asset=$(read_lock "${platform}_asset")
expected=$(read_lock "${platform}_sha256")
url="https://github.com/TradeSkillMaster/wowlua-ls/releases/download/${version}/${asset}"

mkdir -p "$install_dir"

temporary="${binary}.download"
trap 'rm -f "$temporary"' EXIT HUP INT TERM

checksum() {
    if command -v shasum >/dev/null 2>&1; then
        shasum -a 256 "$1" | awk '{ print $1 }'
    elif command -v sha256sum >/dev/null 2>&1; then
        sha256sum "$1" | awk '{ print $1 }'
    else
        echo "shasum or sha256sum is required" >&2
        exit 2
    fi
}

if [ -x "$binary" ] && [ "$(checksum "$binary")" = "$expected" ]; then
    echo "wowlua-ls ${version} already installed"
    exit 0
fi

curl --fail --location --silent --show-error "$url" --output "$temporary"

actual=$(checksum "$temporary")

if [ "$actual" != "$expected" ]; then
    echo "wowlua-ls checksum mismatch: expected ${expected}, got ${actual}" >&2
    exit 1
fi

chmod 0755 "$temporary"
mv "$temporary" "$binary"
trap - EXIT HUP INT TERM
"$binary" --version
