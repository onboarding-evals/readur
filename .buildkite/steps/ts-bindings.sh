#!/usr/bin/env bash
# Rank 2 - Codegen consistency. Mirrors the "Check generated TypeScript bindings
# are up to date" step in test-unit.yml: regenerate the ts-rs bindings from the
# Rust models and fail if the committed files drift.
source .buildkite/lib/common.sh

setup_cargo_home
setup_system_deps build
setup_mise rust

scripts/check-ts-bindings.sh
