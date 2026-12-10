#!/usr/bin/env bash
#
# Generic host-side wrapper: run a step script inside a given image with the
# checkout bind-mounted at its host path. Used for steps that need a specific
# toolchain image (e.g. the helm chart checks run in alpine/helm).
#
# Usage: bash .buildkite/lib/run-in-image.sh <image> <interpreter> <script>
#   e.g. bash .buildkite/lib/run-in-image.sh alpine/helm:4.3.2 sh .buildkite/steps/helm-validate.sh
set -euo pipefail

image="${1:?usage: run-in-image.sh <image> <interpreter> <script>}"
shift

echo "+++ :docker: preparing $image"
docker pull "$image"

echo "+++ :docker: running $* inside $image"
# --entrypoint "" so images with a tool entrypoint (e.g. helm) run our script.
exec docker run --rm \
  --entrypoint "" \
  --volume "$PWD":"$PWD" \
  --workdir "$PWD" \
  "$image" \
  "$@"
