#!/usr/bin/env bash
# Build a Talos Incus VM image from the upstream metal disk image.
# Talos is a virtual-machine OS; do not unpack its partitions as a container rootfs.

set -Eeuo pipefail

TALOS_VERSION="${TALOS_VERSION:-v1.7.6}"
ARCH="${ARCH:-amd64}"
OUTPUT_DIR="${OUTPUT_DIR:-.}"
WORK_DIR="$(mktemp -d)"
trap 'rm -rf "${WORK_DIR}"' EXIT

while [[ $# -gt 0 ]]; do
  case "$1" in
    --version) TALOS_VERSION="$2"; shift 2 ;;
    --arch)    ARCH="$2"; shift 2 ;;
    --output)  OUTPUT_DIR="$2"; shift 2 ;;
    *) echo "Unknown argument: $1" >&2; exit 1 ;;
  esac
done

case "${ARCH}" in
  amd64|x86_64) TALOS_ARCH="amd64"; INCUS_ARCH="x86_64" ;;
  arm64|aarch64) TALOS_ARCH="arm64"; INCUS_ARCH="aarch64" ;;
  *) echo "ERROR: Unsupported arch: ${ARCH}" >&2; exit 1 ;;
esac

command -v qemu-img >/dev/null 2>&1 || {
  echo "ERROR: qemu-img is required (install qemu-utils)." >&2
  exit 1
}
command -v xz >/dev/null 2>&1 || {
  echo "ERROR: xz is required." >&2
  exit 1
}

SERIAL="$(date +%Y%m%d)"
IMAGE_NAME="talos-${TALOS_VERSION}-${TALOS_ARCH}-${SERIAL}"
DOWNLOAD_URL="https://github.com/siderolabs/talos/releases/download/${TALOS_VERSION}/metal-${TALOS_ARCH}.raw.xz"
IMAGE_DIR="${OUTPUT_DIR}/${IMAGE_NAME}"

echo "==> Talos Linux ${TALOS_VERSION} (${TALOS_ARCH})"
echo "    Source: ${DOWNLOAD_URL}"
echo "    Output: ${IMAGE_DIR}/disk.qcow2 + metadata.tar.xz"

mkdir -p "${IMAGE_DIR}"
curl --fail --location --retry 3 --retry-all-errors "${DOWNLOAD_URL}" -o "${WORK_DIR}/metal.raw.xz"
xz --decompress --keep "${WORK_DIR}/metal.raw.xz"

# Incus VM split images require a qcow2 disk plus a metadata tarball.
# Preserve the complete bootable Talos disk; never mount/extract its partitions.
qemu-img convert -p -f raw -O qcow2 "${WORK_DIR}/metal.raw" "${IMAGE_DIR}/disk.qcow2"
qemu-img info --output=json "${IMAGE_DIR}/disk.qcow2" | python3 -c '
import json, sys
image = json.load(sys.stdin)
if image.get("format") != "qcow2" or int(image.get("virtual-size", 0)) <= 0:
    raise SystemExit("Invalid Incus VM disk: expected a non-empty qcow2 image")
'

mkdir -p "${WORK_DIR}/metadata"
cat > "${WORK_DIR}/metadata/metadata.yaml" <<METADATA
architecture: "${INCUS_ARCH}"
creation_date: $(date +%s)
properties:
  description: Talos Linux ${TALOS_VERSION} ${TALOS_ARCH} virtual machine
  os: Talos
  release: "${TALOS_VERSION}"
  variant: metal
  architecture: "${INCUS_ARCH}"
  serial: "${SERIAL}"
templates: {}
METADATA

tar -cJf "${IMAGE_DIR}/metadata.tar.xz" -C "${WORK_DIR}/metadata" metadata.yaml
tar -tJf "${IMAGE_DIR}/metadata.tar.xz" | grep -Fxq metadata.yaml
sha256sum "${IMAGE_DIR}/disk.qcow2" | awk '{print $1}' > "${IMAGE_DIR}/disk.qcow2.sha256"
sha256sum "${IMAGE_DIR}/metadata.tar.xz" | awk '{print $1}' > "${IMAGE_DIR}/metadata.tar.xz.sha256"

echo "==> Validated Talos Incus VM artifact"
ls -lh "${IMAGE_DIR}/"
