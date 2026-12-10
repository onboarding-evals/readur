#!/bin/sh
# Rank 7 - Helm chart lint / validate / unit test. Runs INSIDE alpine/helm:4.3.2
# (see run-in-image.sh). Mirrors .github/workflows/helm-pull-request.yml up to and
# including charts/readur/ci/validate.sh (lint, render, kubeconform schema check,
# env-var check, helm-unittest). The workflow's final manifest-diff PR comment is
# dropped: it only publishes a comment and needs the pull-request context.
set -eu

# Pinned exactly as the workflow pins them (checksums included).
HELM_UNITTEST_VERSION="1.2.1"
HELM_UNITTEST_SHA256="48e86ecc1467b009630e5954375e5d8494139f73b466df5fe8c04fa45b634939"
KUBECONFORM_VERSION="0.7.0"
KUBECONFORM_SHA256="c31518ddd122663b3f3aa874cfe8178cb0988de944f29c74a0b9260920d115d3"

echo "--- installing helm-unittest + kubeconform"
work="$(mktemp -d)"
cd "$work"
wget -q -O unittest.tgz "https://github.com/helm-unittest/helm-unittest/releases/download/v${HELM_UNITTEST_VERSION}/helm-unittest-linux-amd64-${HELM_UNITTEST_VERSION}.tgz"
echo "${HELM_UNITTEST_SHA256}  unittest.tgz" | sha256sum -c -
plugin_dir="$(helm env HELM_PLUGINS)/helm-unittest"
mkdir -p "$plugin_dir"
tar -xzf unittest.tgz -C "$plugin_dir"
wget -q -O kubeconform.tgz "https://github.com/yannh/kubeconform/releases/download/v${KUBECONFORM_VERSION}/kubeconform-linux-amd64.tar.gz"
echo "${KUBECONFORM_SHA256}  kubeconform.tgz" | sha256sum -c -
tar -xzf kubeconform.tgz -C /usr/local/bin kubeconform
helm unittest --help >/dev/null
kubeconform -v
cd - >/dev/null

echo "--- helm dependency build"
helm dependency build charts/readur

echo "--- lint, validate and unit test the chart"
charts/readur/ci/validate.sh
