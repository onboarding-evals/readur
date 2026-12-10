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
docker build --tag readur:ci-build .

echo "--- built image"
docker image inspect readur:ci-build --format 'built {{.Id}} ({{.Size}} bytes)'
