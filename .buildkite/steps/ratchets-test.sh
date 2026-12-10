#!/usr/bin/env bash
# Rank 3 - Lint. The ratchet scripts' own unit tests (ratchets.yml "Ratchet
# script tests"): scripts/ci/test_*.py. Pure Python.
source .buildkite/lib/common.sh

python3 -m unittest discover -s scripts/ci -p 'test_*.py'
