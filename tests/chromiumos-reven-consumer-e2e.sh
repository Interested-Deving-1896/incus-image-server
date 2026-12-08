#!/usr/bin/env bash
# End-to-end fixture test for the ChromiumOS reven -> Incus image wrapper.
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILDER="${ROOT}/unified-image-server/manifests/bin/build-chromiumos-image.sh"
TMP="$(mktemp -d)"
trap 'rm -rf "${TMP}"' EXIT
mkdir -p "${TMP}/fixture/etc" "${TMP}/fixture/usr/local/portage" "${TMP}/bin"
printf 'NAME="ChromiumOS fixture"\n' > "${TMP}/fixture/etc/os-release"
printf 'build-only\n' > "${TMP}/fixture/usr/local/portage/REMOVE-ME"
FIXTURE="${TMP}/chromiumos-stage3-reven-r144-20261204.tar.xz"
tar -cJf "${FIXTURE}" -C "${TMP}/fixture" .

cat > "${TMP}/bin/curl" <<'CURL'
#!/usr/bin/env bash
set -Eeuo pipefail
args=("$@")
joined="$*"
if [[ "${joined}" == *"api.github.com/repos/"*"/releases?per_page=100"* ]]; then
  # Regression fixture: the newest release has no xz asset; resolver must
  # continue to the next release and find the newest compatible reven asset.
  python3 - "${FIXTURE}" <<'PY'
import json, sys
fixture = sys.argv[1]
print(json.dumps([
    {"assets": [{"name": "chromiumos_stage3_r144_20261208.tar.gz",
                 "browser_download_url": "https://example.invalid/newest.tar.gz"}]},
    {"assets": [{"name": "chromiumos-stage3-reven-r144-20261207.tar.xz",
                 "browser_download_url": "file://" + fixture}]}
]))
PY
  exit 0
fi
destination=""
for ((i=0; i<${#args[@]}; i++)); do
  if [[ "${args[i]}" == "-o" ]]; then
    destination="${args[i+1]}"
  fi
done
[[ -n "${destination}" ]] || { echo "curl fixture: missing -o destination" >&2; exit 2; }
cp "${FIXTURE}" "${destination}"
CURL
chmod +x "${TMP}/bin/curl"

export FIXTURE
export PATH="${TMP}/bin:${PATH}"
OUT="${TMP}/out"
"${BUILDER}" --board reven --output "${OUT}"

IMAGE_DIR="$(find "${OUT}" -mindepth 1 -maxdepth 1 -type d -name 'chromiumos-reven-R144-*' -print -quit)"
[[ -n "${IMAGE_DIR}" ]] || { echo "expected R144 output directory was not created" >&2; exit 1; }
[[ -s "${IMAGE_DIR}/rootfs.tar.xz" ]]
[[ -s "${IMAGE_DIR}/metadata.tar.xz" ]]
[[ -s "${IMAGE_DIR}/rootfs.tar.xz.sha256" ]]
[[ -s "${IMAGE_DIR}/metadata.tar.xz.sha256" ]]

tar -tJf "${IMAGE_DIR}/rootfs.tar.xz" | grep -Eq '(^|/)etc/os-release$'
if tar -tJf "${IMAGE_DIR}/rootfs.tar.xz" | grep -q 'usr/local/portage'; then
  echo "build-only Portage tree was not stripped" >&2
  exit 1
fi
METADATA="$(tar -xJOf "${IMAGE_DIR}/metadata.tar.xz" metadata.yaml)"
grep -q '^architecture: "amd64"$' <<<"${METADATA}"
grep -q '^  release: "R144"$' <<<"${METADATA}"
grep -q '^  board: "reven"$' <<<"${METADATA}"
(
  cd "${IMAGE_DIR}"
  [[ "$(sha256sum rootfs.tar.xz | awk '{print $1}')" == "$(cat rootfs.tar.xz.sha256)" ]]
  [[ "$(sha256sum metadata.tar.xz | awk '{print $1}')" == "$(cat metadata.tar.xz.sha256)" ]]
)
echo "PASS: newest compatible release resolution, R144 inference, extraction, stripping, Incus packaging, metadata, and checksums"
