#!/usr/bin/env bash
# Prints the newest released version in claude-code/CHANGELOG.md: the first
# heading with a date (`## 1.4.0 - 2026-12-23`, brackets allowed), the same
# definition of "released" as security-release.yml. Empty without one.
set -euo pipefail
cd "$(dirname "$0")/../.."
heading='^## \[?([0-9]+\.[0-9]+\.[0-9]+)\]? - [0-9]{4}-[0-9]{2}-[0-9]{2}[[:space:]]*$'
sed -nE "/${heading}/{s/${heading}/\\1/p;q;}" claude-code/CHANGELOG.md
