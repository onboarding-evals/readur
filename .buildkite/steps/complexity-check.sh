#!/usr/bin/env bash
# Rank 3 - Lint. The cognitive-complexity ratchet from .github/workflows/ratchets.yml
# (`mise run complexity-check`): a full clippy over all targets/features that fails
# if the number of over-threshold functions exceeds the frozen budget.
source .buildkite/lib/common.sh

setup_cargo_home
setup_system_deps build
setup_mise rust

mise run complexity-check
