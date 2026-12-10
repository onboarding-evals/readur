#!/usr/bin/env bash
# Rank 2 - Build the frontend. The production vite build the Docker image ships
# and the e2e workflow's "Build frontend" step performs (`mise run frontend-build`).
source .buildkite/lib/common.sh

setup_npm_cache
setup_mise_node

cd frontend
npm ci --prefer-offline --no-audit --no-fund
npm run build
