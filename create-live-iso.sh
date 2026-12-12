#!/bin/bash
set -euo pipefail

ISONAME="debian-trixie-live-tor-arm64.iso"
OUTDIR="./output"
IMGDIR="./medium"
LABEL="DEBIAN_LIVE"

# Clear medium directory of .DS_Store files
find "${IMGDIR}" -name '.DS_Store' -type f -delete
# Create the live directory if it doesn't exist
mkdir -p "${IMGDIR}/live"
# Copy over generated files to the medium directory
install -m 0644 "${OUTDIR}/fs.squashfs" \
    "${IMGDIR}/live/fs.squashfs"
install -m 0644 "${OUTDIR}/vmlinuz" \
    "${IMGDIR}/live/vmlinuz"
install -m 0644 "${OUTDIR}/initrd.img" \
    "${IMGDIR}/live/initrd.img"
install -m 0644 "${OUTDIR}/README.txt" \
    "${IMGDIR}/README.txt"
# Create the ISO image using grub-mkrescue
grub-mkrescue \
    -o "${OUTDIR}/${ISONAME}" \
    -volid ${LABEL} \
    "${IMGDIR}"
echo "ISO image created at ${OUTDIR}/${ISONAME}"
