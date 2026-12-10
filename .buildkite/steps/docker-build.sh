#!/usr/bin/env bash
# Rank 7 - Container image build. Mirrors the pull-request job in
# .github/workflows/docker-build.yml, which builds the linux/amd64 image on PRs
# with push=false. Here we build the image and do not push it (no registry
# credentials needed, and none are used).
#
# Runs on the host (the agent has Docker); the multi-stage Dockerfile pulls
# node:26-bookworm and rust:1.100-bookworm itself.
set -euo pipefail

echo "+++ :docker: building the readur image (no push)"
# The hosted agent's buildx uses a remote/buildkit driver, so without --push or
# --load the result stays in the build cache (not the local image store). That is
# fine here: a successful build is the check, and we deliberately do not push. A
# non-zero exit from any Dockerfile stage fails the step.
docker build --tag readur:ci-build .

echo "--- image built successfully (not pushed)"
