#!/usr/bin/env bash
# Rank 3 - Lint. The file-length ratchet (test-unit.yml "File-length ratchet" /
# ratchets.yml): no source file over the cap, no baselined file grows. Pure
# Python, uses the agent's preinstalled python3.
source .buildkite/lib/common.sh

python3 scripts/lint-file-length.py
