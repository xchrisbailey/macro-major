#!/usr/bin/env sh
set -eu
git config core.hooksPath .githooks
echo "Installed .githooks via core.hooksPath"
