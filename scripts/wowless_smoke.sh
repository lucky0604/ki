#!/bin/sh
set -eu

if ! command -v docker >/dev/null 2>&1; then
    echo "wowless smoke blocked: Docker is unavailable; owner=BUILD; exit=install Docker" >&2
    exit 2
fi

echo "wowless smoke is locked but runner wiring is pending the first cloned container" >&2
exit 3
