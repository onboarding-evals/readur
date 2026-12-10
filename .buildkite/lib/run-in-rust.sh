#!/usr/bin/env bash
#
# Host-side wrapper for the Rust steps. Runs the given step script inside the
# project's pinned build image (rust:1.100-bookworm), because the hosted agent OS
# (Ubuntu 22.04) ships tesseract 4.1 and Python 3.10, while the crate needs
# tesseract 5 headers and the pinned ocrmypdf needs Python >= 3.11 (both present
# on Debian bookworm, which this image is built on). This matches the project's
# own Dockerfile (`FROM rust:1.100-bookworm`).
#
# The checkout is bind-mounted at the same path it has on the host so the step
# `cache:` (which persists .cargo-home under the checkout) is visible to cargo in
# the container.
#
# If READUR_NEED_POSTGRES=1, a postgres:18 sidecar is started on the host first and
# the container is given READUR_TEST_POSTGRES_URL + the host network, so the
# project's `test_db` helper connects to it instead of starting its own
# testcontainer (there is no Docker socket inside the container). This is what the
# "Rust unit tests" step needs: a handful of its --lib tests create per-test
# databases. (The GitHub unit-test job relies on testcontainers/Docker on the
# runner for the same tests.)
#
# Usage: bash .buildkite/lib/run-in-rust.sh .buildkite/steps/<step>.sh
set -euo pipefail

script="${1:?usage: run-in-rust.sh <step-script>}"
image="rust:1.100-bookworm"

docker_args=(
  --rm
  --volume "$PWD":"$PWD"
  --workdir "$PWD"
  --env CARGO_TERM_COLOR
)

if [ "${READUR_NEED_POSTGRES:-}" = "1" ]; then
  pg_image="postgres:18"
  pg_name="readur-pg-${BUILDKITE_JOB_ID:-$$}"
  pg_url="postgres://readur:readur@localhost:5432/readur"

  cleanup() { docker rm -f "$pg_name" >/dev/null 2>&1 || true; }
  trap cleanup EXIT

  echo "+++ :postgres: starting $pg_image sidecar"
  docker pull "$pg_image"
  docker run -d --name "$pg_name" \
    -e POSTGRES_USER=readur \
    -e POSTGRES_PASSWORD=readur \
    -e POSTGRES_DB=readur \
    -p 5432:5432 \
    "$pg_image"

  echo "--- waiting for postgres to accept connections"
  ready=0
  for _ in $(seq 1 30); do
    if docker exec "$pg_name" pg_isready -U readur -d readur >/dev/null 2>&1; then
      ready=1
      echo "postgres is ready"
      break
    fi
    sleep 2
  done
  if [ "$ready" -ne 1 ]; then
    echo "::error::postgres sidecar did not become ready" >&2
    docker logs "$pg_name" 2>&1 | tail -n 30 || true
    exit 1
  fi

  # Share the host network so the test process reaches the published port, and
  # tell test_db to use this server rather than a testcontainer.
  docker_args+=(--network host --env "READUR_TEST_POSTGRES_URL=$pg_url")
fi

echo "+++ :docker: preparing $image"
docker pull "$image"

echo "+++ :rust: running $script inside $image"
exec docker run "${docker_args[@]}" "$image" bash "$script"
