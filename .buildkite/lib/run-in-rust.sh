#!/usr/bin/env bash
#
# Host-side wrapper for the Rust steps. Runs the given step script inside the
# project's pinned build image (rust:1.100-bookworm), because the hosted agent OS
# (Ubuntu 22.04) ships tesseract 4.1 and Python 3.10, while the crate needs
# tesseract 5 headers and the pinned ocrmypdf needs Python >= 3.11 (both present
# on Debian bookworm, which this image is built on). This matches the project's
# own Dockerfile (`FROM rust:1.100-bookworm`).
#
# The checkout is bind-mounted at the same path it has on the host so the step
# `cache:` (which persists .cargo-home under the checkout) is visible to cargo in
# the container.
#
# Usage: bash .buildkite/lib/run-in-rust.sh .buildkite/steps/<step>.sh
set -euo pipefail

script="${1:?usage: run-in-rust.sh <step-script>}"
image="rust:1.100-bookworm"

echo "+++ :docker: preparing $image"
docker pull "$image"

echo "+++ :rust: running $script inside $image"
exec docker run --rm \
  --volume "$PWD":"$PWD" \
  --workdir "$PWD" \
  --env CARGO_TERM_COLOR \
  "$image" \
  bash "$script"
