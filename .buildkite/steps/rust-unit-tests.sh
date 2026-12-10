#!/usr/bin/env bash
# Rank 1 - Rust unit tests. Mirrors the "Rust unit tests" job in
# .github/workflows/test-unit.yml: cargo test --lib and the unit_tests suite.
source .buildkite/lib/common.sh

setup_cargo_home
setup_system_deps runtime
setup_mise rust

export RUST_BACKTRACE=1
cargo test --lib --no-fail-fast
cargo test --tests unit_tests --no-fail-fast
