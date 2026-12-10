#!/usr/bin/env bash
# Rank 1 - Frontend unit tests. Mirrors the "Frontend unit tests" job in
# test-unit.yml: vitest unit suite with coverage (the coverage report is produced
# but not uploaded here).
source .buildkite/lib/common.sh

setup_npm_cache
setup_mise node

cd frontend
npm ci --prefer-offline --no-audit --no-fund
npm run test:unit:coverage
