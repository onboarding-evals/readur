#!/usr/bin/env bash
# Rank 2 - Compile the project. Runs INSIDE rust:1.100-bookworm (see run-in-rust.sh).
# Mirrors the "Build server" / e2e "Build backend" jobs: a release build of the
# readur binary (without uploading it).
source .buildkite/lib/common.sh

setup_cargo_home
setup_system_deps build

export RUST_BACKTRACE=1
cargo --version
cargo build --release
