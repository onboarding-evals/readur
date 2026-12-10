#!/usr/bin/env bash
# Rank 1 - Rust unit tests. Runs INSIDE rust:1.100-bookworm (see run-in-rust.sh).
# Mirrors the "Rust unit tests" job in .github/workflows/test-unit.yml.
source .buildkite/lib/common.sh

setup_cargo_home
setup_system_deps runtime

export RUST_BACKTRACE=1
cargo --version
cargo test --lib --no-fail-fast
cargo test --tests unit_tests --no-fail-fast
