#!/usr/bin/env bash
# Rank 4 - Frontend integration tests. Mirrors the "Frontend Integration Tests"
# job in .github/workflows/test-integration.yml: the vitest integration suite.
# These run in jsdom and need no backend service (CI runs them with no services).
source .buildkite/lib/common.sh

setup_npm_cache
setup_mise_node

cd frontend
npm ci --prefer-offline --no-audit --no-fund
npm run test:integration
