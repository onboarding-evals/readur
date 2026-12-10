#!/usr/bin/env bash
# Rank 3 - Lint. The locale parity gate (test-unit.yml "Locale parity"):
# en/de/es/fr translation files must share an identical key set.
source .buildkite/lib/common.sh

setup_mise_node

node scripts/check-locale-parity.mjs
