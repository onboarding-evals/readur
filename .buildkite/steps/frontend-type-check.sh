#!/usr/bin/env bash
# Rank 2 - Type check. Mirrors the two type-check steps of the "Frontend unit
# tests" job in test-unit.yml: tsc over the app and over the test files.
source .buildkite/lib/common.sh

setup_npm_cache
setup_mise_node

cd frontend
npm ci --prefer-offline --no-audit --no-fund
npm run type-check
npm run type-check:test
