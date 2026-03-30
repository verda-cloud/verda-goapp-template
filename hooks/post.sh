#!/usr/bin/env bash
# Runs only during `verdactl gen new --allow-hooks` when processing this template.
# It is NOT copied into generated projects (see verda-gen.yaml template.ignore).
#
# Git hooks for generated repos live under githooks/ — use `make hooks.install`.
set -euo pipefail

cd "$VERDA_GEN_OUTPUT_DIR"

if [ -f go.mod ]; then
    echo "Running go mod tidy..."
    go mod tidy
fi
