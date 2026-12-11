#!/usr/bin/env bash
# Real-artifact end-to-end test for the published ChromiumOS reven release.
# Downloads the newest compatible release asset, verifies GitHub's published
# SHA-256 digest, and runs the same Incus consumer used in production.
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILDER="${ROOT}/unified-image-server/manifests/bin/build-chromiumos-image.sh"
REPO="Interested-Deving-1896/chromiumos-stage3"
TMP="${RUNNER_TEMP:-$(mktemp -d)}"
WORK="${TMP}/chromiumos-reven-real-e2e"
mkdir -p "${WORK}"
trap 'rm -rf "${WORK}"' EXIT

RELEASES="${WORK}/releases.json"
curl -fsSL -H "Accept: application/vnd.github+json" -H "Authorization: Bearer ${GH_TOKEN:?GH_TOKEN is required for release API access}" "https://api.github.com/repos/${REPO}/releases?per_page=100" -o "${RELEASES}"

mapfile -t ASSET < <(python3 - "${RELEASES}" <<'PY'
import json
import re
import sys

with open(sys.argv[1], encoding="utf-8") as stream:
    releases = json.load(stream)

pattern = re.compile(r"^chromiumos-stage3-reven-r[0-9]+-[0-9]{8}\.tar\.xz$")
for release in releases:
    for asset in release.get("assets", []):
        name = asset.get("name", "")
        url = asset.get("browser_download_url", "")
        digest = asset.get("digest", "")
        if pattern.fullmatch(name) and url and digest.startswith("sha256:"):
            print(name)
            print(url)
            print(digest.removeprefix("sha256:"))
            raise SystemExit(0)
raise SystemExit("No published reven .tar.xz asset with a SHA-256 digest was found")
PY
)

[[ "${#ASSET[@]}" -eq 3 ]] || { echo "Could not resolve a complete release asset record" >&2; exit 1; }
ASSET_NAME="${ASSET[0]}"
ASSET_URL="${ASSET[1]}"
EXPECTED_SHA256="${ASSET[2]}"
ARCHIVE="${WORK}/${ASSET_NAME}"

echo "==> Downloading real release asset: ${ASSET_NAME}"
curl -fL --retry 3 --retry-delay 2 -H "Authorization: Bearer ${GH_TOKEN:?GH_TOKEN is required for release asset access}" "${ASSET_URL}" -o "${ARCHIVE}"
echo "${EXPECTED_SHA256}  ${ARCHIVE}" | sha256sum --check

OUT="${WORK}/incus-output"
STAGE3_TARBALL_URL="file://${ARCHIVE}" "${BUILDER}" --board reven --output "${OUT}"

RELEASE="$(printf '%s' "${ASSET_NAME}" | sed -nE 's/.*-r([0-9]+)-[0-9]{8}\.tar\.xz$/R\1/p')"
[[ -n "${RELEASE}" ]] || { echo "Could not infer release from ${ASSET_NAME}" >&2; exit 1; }
IMAGE_DIR="$(find "${OUT}" -mindepth 1 -maxdepth 1 -type d -name "chromiumos-reven-${RELEASE}-*" -print -quit)"
[[ -n "${IMAGE_DIR}" ]] || { echo "Expected Incus output directory for ${RELEASE} was not created" >&2; exit 1; }
[[ -s "${IMAGE_DIR}/rootfs.tar.xz" ]]
[[ -s "${IMAGE_DIR}/metadata.tar.xz" ]]

METADATA="$(tar -xJOf "${IMAGE_DIR}/metadata.tar.xz" metadata.yaml)"
grep -q '^architecture: "amd64"$' <<<"${METADATA}"
grep -q "^  release: \"${RELEASE}\"$" <<<"${METADATA}"
grep -q '^  board: "reven"$' <<<"${METADATA}"
tar -tJf "${IMAGE_DIR}/rootfs.tar.xz" >/dev/null
(
  cd "${IMAGE_DIR}"
  [[ "$(sha256sum rootfs.tar.xz | awk '{print $1}')" == "$(cat rootfs.tar.xz.sha256)" ]]
  [[ "$(sha256sum metadata.tar.xz | awk '{print $1}')" == "$(cat metadata.tar.xz.sha256)" ]]
)
echo "PASS: real release download, upstream SHA-256 verification, Incus repackaging, ${RELEASE} metadata, and output checksums"
