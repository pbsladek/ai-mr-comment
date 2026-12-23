#!/usr/bin/env bash
set -euo pipefail

scripts="$(cd "$(dirname "$0")/../.github/scripts" && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "${tmp}"' EXIT
cd "${tmp}"
mkdir dist
sha="$(printf '%064d' 1)"
commit="$(printf '%040d' 2)"
printf '%s  archive.tar.gz\n' "${sha}" > dist/checksums.txt
image="pwbsladek/ai-mr-comment"
export GITHUB_RUN_ID=12345

for tag in v1.2.3 v1.2.3-rc.1; do
  GITHUB_OUTPUT=standard "${scripts}/compute-docker-tags.sh" "${tag}" "${image}"
  GITHUB_OUTPUT=fips "${scripts}/compute-docker-tags.sh" "${tag}" "${image}" -fips
  DOCKER_FIPS_IMAGE="${image}" DOCKER_FIPS_TAGS="$(tail -1 fips | cut -d= -f2)" DOCKER_FIPS_DIGEST="sha256:${sha}" \
    "${scripts}/generate-release-manifest.sh" "${tag}" "${commit}" "https://example.org/${tag}.tar.gz" "${sha}" \
      "${image}" "$(tail -1 standard | cut -d= -f2)" "sha256:${sha}" dist/release-manifest.json

  jq -e --arg tag "${tag}" --arg image "${image}" '
    def tags($suffix):
      [$image + ":" + $tag + $suffix] +
      (if ($tag | contains("-")) then [] else [$image + ":latest" + $suffix] end);
    .release_run_id == "12345" and .tag == $tag and
    .docker.published and .docker.tags == tags("") and
    .docker_fips.published and .docker_fips.tags == tags("-fips")
  ' dist/release-manifest.json >/dev/null
done
