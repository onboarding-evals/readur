#!/usr/bin/env bash
# Rank 2 - Compile the project. Mirrors the "Build server" / e2e "Build backend"
# jobs: a release build of the readur binary (without uploading it).
source .buildkite/lib/common.sh

setup_cargo_home
setup_system_deps build
setup_mise rust

export RUST_BACKTRACE=1
cargo build --release
