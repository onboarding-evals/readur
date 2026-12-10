#!/usr/bin/env bash
#
# Shared helpers for readur's Buildkite steps.
#
# Every step runs on a fresh hosted agent (Ubuntu 22.04, root, Docker + apt
# available, Node 20 and Python 3.10 preinstalled, no Rust), so each step
# installs the toolchain and system libraries it needs. Source this file from a
# step script (the working directory is always the repository root), then call
# the setup_* helpers you need.
#
#   source .buildkite/lib/common.sh
#   setup_cargo_home
#   setup_system_deps runtime
#   setup_mise rust

set -euo pipefail

# apt packages.
#   setup_system_deps build    -> the headers/libraries needed to COMPILE the
#                                 crate: pkg-config, libclang (bindgen), clang,
#                                 tesseract + leptonica dev headers, openssl.
#   setup_system_deps runtime  -> the above plus the OCR command-line tools the
#                                 tests shell out to, matching the apt list in
#                                 .github/workflows/test-unit.yml.
setup_system_deps() {
  export DEBIAN_FRONTEND=noninteractive
  apt-get update
  apt-get install -y --no-install-recommends \
    pkg-config \
    libclang-dev \
    clang \
    libtesseract-dev \
    libleptonica-dev \
    libssl-dev \
    ca-certificates \
    curl \
    git

  if [ "${1:-}" = "runtime" ]; then
    apt-get install -y --no-install-recommends \
      tesseract-ocr \
      tesseract-ocr-eng \
      tesseract-ocr-spa \
      tesseract-ocr-fra \
      tesseract-ocr-deu \
      tesseract-ocr-ita \
      tesseract-ocr-por \
      poppler-utils \
      ghostscript \
      unpaper \
      pngquant \
      python3 \
      python3-pip \
      antiword \
      catdoc
    # Pinned ocrmypdf from PyPI, exactly as CI installs it (the apt package is
    # older). Renovate bumps this pin upstream.
    pip3 install --no-cache-dir 'ocrmypdf==17.14.2'
  fi
}

# Relocate Cargo's registry/git/bin into the workspace so the step `cache:` can
# persist the downloaded crate sources between builds. Call before setup_mise.
setup_cargo_home() {
  export CARGO_HOME="$PWD/.cargo-home"
  mkdir -p "$CARGO_HOME"
}

# Point npm's download cache at the workspace for the same reason.
setup_npm_cache() {
  export NPM_CONFIG_CACHE="$PWD/.npm-cache"
  mkdir -p "$NPM_CONFIG_CACHE"
}

# Install the pinned toolchain from .mise/config.toml (+ .mise/mise.lock) and put
# it on PATH for the rest of the step. Pass the tools to install; default is
# "rust node". Mirrors how the project's own ratchets workflow uses mise.
setup_mise() {
  local tools="${*:-rust node}"
  export MISE_DATA_DIR="${MISE_DATA_DIR:-$HOME/.local/share/mise}"
  export MISE_YES=1
  # A task must not pull in [tools] it does not declare (e.g. node for a
  # Rust-only clippy task).
  export MISE_TASK_RUN_AUTO_INSTALL=false

  if ! command -v mise >/dev/null 2>&1; then
    curl -fsSL https://mise.run | sh
  fi
  export PATH="$HOME/.local/bin:$PATH"
  mise trust --all >/dev/null 2>&1 || true

  local t
  for t in $tools; do
    mise install "$t"
    PATH="$(mise where "$t")/bin:$PATH"
  done
  export PATH="${CARGO_HOME:-$HOME/.cargo}/bin:$PATH"

  echo "--- toolchain versions"
  command -v cargo >/dev/null 2>&1 && cargo --version || true
  command -v rustc >/dev/null 2>&1 && rustc --version || true
  command -v node  >/dev/null 2>&1 && node  --version || true
  command -v npm   >/dev/null 2>&1 && npm   --version || true
}
