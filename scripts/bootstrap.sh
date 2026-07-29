#!/bin/sh
set -eu

if [ -d "${HOME}/.luarocks/bin" ]; then
    PATH="${HOME}/.luarocks/bin:${PATH}"
    export PATH
fi

missing=""
lua54="/opt/homebrew/opt/lua@5.4/bin/lua"

require_tool() {
    if ! command -v "$1" >/dev/null 2>&1; then
        missing="${missing} $1"
    fi
}

require_tool make
require_tool zip
require_tool unzip
require_tool shasum
require_tool stylua
require_tool luarocks
require_tool busted
require_tool luacheck

if [ ! -x "$lua54" ]; then
    missing="${missing} lua@5.4"
fi

if command -v luajit >/dev/null 2>&1; then
    :
elif [ -x /opt/homebrew/opt/luajit/bin/luajit ]; then
    echo "luajit: /opt/homebrew/opt/luajit/bin/luajit"
else
    missing="${missing} luajit"
fi

if [ -n "$missing" ] && [ "${INSTALL:-0}" != "1" ]; then
    echo "missing tools:${missing}" >&2
    echo "macOS: INSTALL=1 make bootstrap" >&2
    exit 2
fi

if [ -n "$missing" ]; then
    if ! command -v brew >/dev/null 2>&1; then
        echo "automatic bootstrap currently supports Homebrew; install missing tools manually" >&2
        exit 2
    fi

    HOMEBREW_NO_AUTO_UPDATE=1 \
    HOMEBREW_NO_INSTALLED_DEPENDENTS_CHECK=1 \
    HOMEBREW_API_DOMAIN=https://formulae.brew.sh/api \
    HOMEBREW_BOTTLE_DOMAIN=https://ghcr.io/v2/homebrew/core \
        brew install lua@5.4 luarocks stylua

    luarocks --lua-version=5.4 --lua-dir=/opt/homebrew/opt/lua@5.4 install busted
    luarocks --lua-version=5.4 --lua-dir=/opt/homebrew/opt/lua@5.4 install luacheck
    luarocks --lua-version=5.4 --lua-dir=/opt/homebrew/opt/lua@5.4 install luacov
fi

"$(dirname "$0")/install_wowlua_ls.sh"

"$lua54" -v
luajit --version 2>/dev/null || /opt/homebrew/opt/luajit/bin/luajit -v
busted --version
luacheck --version
stylua --version
"$(dirname "$0")/../tools/bin/wowlua_ls" --version
echo "toolchain ok"
