#!/usr/bin/env bash
# Rank 3 - Lint. Runs INSIDE rust:1.100-bookworm (see run-in-rust.sh).
# The cognitive-complexity ratchet from .github/workflows/ratchets.yml. This
# replicates the `complexity-check` task in .mise/config.toml verbatim (BUDGET and
# the clippy invocation are kept in sync with that task) because mise is not used
# inside the container - the image already provides the pinned toolchain.
source .buildkite/lib/common.sh

setup_cargo_home
setup_system_deps build

# The official rust image ships a minimal profile; clippy may be absent.
rustup component add clippy >/dev/null 2>&1 || true

# --- begin: mirror of `mise run complexity-check` (.mise/config.toml) ---------
set -eu
BUDGET=89
OUT=$(cargo clippy --all-targets --all-features -q -- -A clippy::all -W clippy::cognitive_complexity 2>&1) || {
  printf '%s\n' "$OUT" >&2
  echo "error: clippy failed to build the crate; the complexity count would be meaningless." >&2
  exit 1
}
COUNT=$(printf '%s\n' "$OUT" | grep -A1 'cognitive complexity of' | grep -oE '[-]{2}> [^ ]+' | sort -u | wc -l)
echo "==> functions above the cognitive-complexity threshold: $COUNT (budget: $BUDGET)"
if [ "$COUNT" -gt "$BUDGET" ]; then
  echo "error: $COUNT function(s) exceed the cognitive-complexity threshold (budget $BUDGET)." >&2
  echo "Run 'mise run complexity' to list them; extract pure, unit-testable" >&2
  echo "helpers instead of raising BUDGET." >&2
  exit 1
fi
if [ "$COUNT" -lt "$BUDGET" ]; then
  echo "note: $COUNT is below the budget of $BUDGET -- lower BUDGET in" >&2
  echo ".mise/config.toml to $COUNT so the improvement is locked in." >&2
fi
# --- end: mirror of `mise run complexity-check` ------------------------------
