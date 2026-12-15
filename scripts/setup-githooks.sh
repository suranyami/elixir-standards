#!/usr/bin/env bash
#
# Point git at the tracked hooks. Run once per clone:
#
#   scripts/setup-githooks.sh
#
# Why a hooks path at all: `.git/hooks/` is not committed, so a hook living
# there exists on exactly one machine. Tracked hooks under `.githooks/` plus
# `core.hooksPath` means the gate is the same for everyone, and a hook change is
# a reviewable diff.
set -euo pipefail

root="$(git rev-parse --show-toplevel)"
chmod +x "$root"/.githooks/*
git config core.hooksPath .githooks

echo "core.hooksPath = .githooks"
echo "hooks: $(ls "$root"/.githooks | tr '\n' ' ')"
