#!/usr/bin/env bash
set -euo pipefail

bash -n scripts/install.sh
bash -n .github/scripts/generate-release-manifest.sh
bash -n .github/scripts/upload-release-assets.sh
bash -n .github/scripts/verify-release-assets.sh
bash -n .github/scripts/write-release-summary.sh
bash scripts/install_test.sh
bash scripts/release_test.sh
