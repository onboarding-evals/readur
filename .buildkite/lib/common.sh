#!/usr/bin/env bash
#
# Shared helpers for readur's Buildkite steps.
#
# The hosted agents are Ubuntu 22.04 (root, Docker + apt available, Node 20 and
# Python 3.10 preinstalled, no Rust). That is too old for this project: the
# tesseract-sys/tesseract-plumbing crates need libtesseract 5 headers (22.04 has
# 4.1) and the pinned ocrmypdf needs Python >= 3.11 (22.04 has 3.10). So the Rust
# steps run inside the project's pinned build image (rust:1.100-bookworm, i.e.
# Debian bookworm -> tesseract 5.3 + Python 3.11) via .buildkite/lib/run-in-rust.sh,
# and these apt/pip helpers run there. The Node/Python-only steps run on the host
# and use mise for the pinned Node.
#
# Source this file from a step script (the working directory is always the
# repository root), then call the setup_* helpers you need.

set -euo pipefail

# apt packages (Debian bookworm, inside the Rust container).
#   setup_system_deps build    -> headers/libraries to COMPILE the crate:
#                                 pkg-config, libclang (bindgen), clang,
#                                 tesseract + leptonica dev headers, openssl.
#   setup_system_deps runtime  -> the above plus the OCR command-line tools the
#                                 tests shell out to, matching test-unit.yml.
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
    # Pinned ocrmypdf from PyPI, as CI installs it. --break-system-packages
    # because bookworm's system Python is PEP 668 "externally managed".
    pip3 install --no-cache-dir --break-system-packages 'ocrmypdf==17.14.2'
  fi

  # check-ts-bindings.sh runs `git diff`; the checkout is bind-mounted from the
  # host so git would otherwise refuse it as "dubious ownership".
  git config --global --add safe.directory '*' || true
}

# Keep Cargo's registry/git/bin inside the workspace (not the image's global
# CARGO_HOME) so everything the step writes stays under the checkout. Cargo itself
# stays on PATH from the image; only its data directory moves.
setup_cargo_home() {
  export CARGO_HOME="$PWD/.cargo-home"
  mkdir -p "$CARGO_HOME"
  export PATH="$CARGO_HOME/bin:$PATH"
}

# Point npm's download cache at the workspace (kept under the checkout).
setup_npm_cache() {
  export NPM_CONFIG_CACHE="$PWD/.npm-cache"
  mkdir -p "$NPM_CONFIG_CACHE"
}

# Install the pinned Node from .mise/config.toml (+ .mise/mise.lock) and put it on
# PATH. Used by the host-side Node/locale steps.
setup_mise_node() {
  export MISE_DATA_DIR="${MISE_DATA_DIR:-$HOME/.local/share/mise}"
  export MISE_YES=1
  if ! command -v mise >/dev/null 2>&1; then
    curl -fsSL https://mise.run | sh
  fi
  export PATH="$HOME/.local/bin:$PATH"
  mise trust --all >/dev/null 2>&1 || true
  mise install node
  export PATH="$(mise where node)/bin:$PATH"
  echo "--- node toolchain"
  node --version
  npm --version
}
