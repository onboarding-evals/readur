#!/usr/bin/env bash
#
# Shared setup helpers sourced by the steps in .buildkite/pipeline.yml.
#
# The hosted Buildkite agents do not ship the project's pinned toolchain or the
# OCR system libraries, so every step bootstraps exactly what it needs:
#   - mise (https://mise.run) installs the versions pinned in .mise/config.toml
#     (Rust 1.100.1, Node 26.13.1) so a build uses the same tools as the repo.
#   - the OCR stack (tesseract/leptonica headers for bindgen, plus the runtime
#     binaries the Rust tests shell out to) is installed from apt, mirroring the
#     "Install system dependencies" step in .github/workflows/test-unit.yml.
#
# Downloaded toolchains and dependency caches live under .bk-cache/ (repo-root
# relative) so the pipeline can persist them in a hosted-agent cache volume.

set -euo pipefail

export DEBIAN_FRONTEND=noninteractive
# Repo-root relative; evaluated when this file is sourced (before any cd).
export BK_CACHE_DIR="${PWD}/.bk-cache"
export MISE_DATA_DIR="${BK_CACHE_DIR}/mise"
export CARGO_HOME="${BK_CACHE_DIR}/cargo"
export npm_config_cache="${BK_CACHE_DIR}/npm"

SUDO=""
if [ "$(id -u)" -ne 0 ]; then SUDO="sudo"; fi

apt_install() {
  $SUDO apt-get update -qq
  $SUDO apt-get install -y --no-install-recommends "$@"
}

# Headers needed to compile the crate (bindgen -> libclang, OCR -> tesseract/
# leptonica, OpenSSL, pkg-config). Required by any step that runs cargo.
install_build_deps() {
  apt_install \
    libtesseract-dev libleptonica-dev pkg-config libclang-dev clang \
    libssl-dev
}

# Runtime binaries the Rust tests invoke (OCR languages + document tooling).
# Mirrors test-unit.yml. ocrmypdf is pinned there to 17.14.2.
install_ocr_runtime() {
  apt_install \
    tesseract-ocr tesseract-ocr-eng tesseract-ocr-spa tesseract-ocr-fra \
    tesseract-ocr-deu tesseract-ocr-ita tesseract-ocr-por \
    poppler-utils ghostscript unpaper pngquant python3 python3-pip \
    antiword catdoc
  # ocrmypdf is pinned to 17.14.2, which needs a newer Python than the hosted
  # agent ships (Ubuntu 22.04 -> Python 3.10; 17.x requires >=3.12). It is an
  # OCR *runtime* binary: the Rust unit tests shell out to it but are written to
  # accept "ocrmypdf is not available" as a valid outcome (see src/tests/
  # ocr_tests.rs), so its absence does not fail the check. Install the pin when
  # the platform allows it, otherwise continue without it.
  if ! pip3 install --no-cache-dir 'ocrmypdf==17.14.2'; then
    echo "WARNING: cannot install pinned ocrmypdf 17.14.2 on $(python3 --version 2>&1); continuing without it (the unit tests tolerate its absence)." >&2
  fi
}

ensure_python() {
  command -v python3 >/dev/null 2>&1 || apt_install python3
}

ensure_curl() {
  command -v curl >/dev/null 2>&1 || apt_install curl ca-certificates
}

# Install mise and put its shims on PATH so `cargo`, `node`, `npm` resolve to the
# pinned versions. Call `mise install <tool>` afterwards for the tools a step uses.
setup_mise() {
  ensure_curl
  if ! command -v mise >/dev/null 2>&1; then
    curl -fsSL https://mise.run | sh
  fi
  export PATH="${HOME}/.local/bin:${MISE_DATA_DIR}/shims:${PATH}"
  mise trust --yes "${PWD}/.mise/config.toml" >/dev/null 2>&1 || mise trust --yes
}
