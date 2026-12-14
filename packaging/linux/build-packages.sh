#!/usr/bin/env bash
set -euo pipefail
umask 022

VERSION="1.0.0"
ARCH="amd64"
PKG_NAME="icmcreate"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/../.." && pwd)"
DIST_DIR="${ROOT_DIR}/dist"

mkdir -p "${DIST_DIR}"

if [[ ! -x "${ROOT_DIR}/bin/icmCreateEN" || ! -x "${ROOT_DIR}/bin/icmCreatePt" ]]; then
  echo "Error: Linux 64-bit binaries not found in bin/." >&2
  exit 1
fi

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "${TMP_DIR}"' EXIT

# =============================================================================
# 1. Build Debian/Ubuntu .deb package
# =============================================================================
DEB_ROOT="${TMP_DIR}/${PKG_NAME}_${VERSION}_${ARCH}"
mkdir -p "${DEB_ROOT}/DEBIAN" \
         "${DEB_ROOT}/usr/bin" \
         "${DEB_ROOT}/usr/share/applications" \
         "${DEB_ROOT}/usr/share/icons/hicolor/512x512/apps" \
         "${DEB_ROOT}/usr/share/icons/hicolor/scalable/apps" \
         "${DEB_ROOT}/usr/share/doc/${PKG_NAME}"

install -m 0755 "${ROOT_DIR}/bin/icmCreateEN"             "${DEB_ROOT}/usr/bin/icmCreateEN"
install -m 0755 "${ROOT_DIR}/bin/icmCreatePt"             "${DEB_ROOT}/usr/bin/icmCreatePt"
install -m 0755 "${SCRIPT_DIR}/icmcreate"                 "${DEB_ROOT}/usr/bin/icmcreate"
install -m 0644 "${SCRIPT_DIR}/icmcreate.desktop"         "${DEB_ROOT}/usr/share/applications/icmcreate.desktop"
install -m 0644 "${ROOT_DIR}/assets/icmCreate.png"        "${DEB_ROOT}/usr/share/icons/hicolor/512x512/apps/icmcreate.png"
install -m 0644 "${ROOT_DIR}/assets/icmCreate.svg"        "${DEB_ROOT}/usr/share/icons/hicolor/scalable/apps/icmcreate.svg"
install -m 0644 "${ROOT_DIR}/README.md"                   "${DEB_ROOT}/usr/share/doc/${PKG_NAME}/README.md"
install -m 0644 "${ROOT_DIR}/LICENSE"                     "${DEB_ROOT}/usr/share/doc/${PKG_NAME}/copyright"

INSTALLED_SIZE="$(du -sk "${DEB_ROOT}/usr" | awk '{print $1}')"

cat > "${DEB_ROOT}/DEBIAN/control" <<EOF
Package: ${PKG_NAME}
Version: ${VERSION}
Section: devel
Priority: optional
Architecture: ${ARCH}
Installed-Size: ${INSTALLED_SIZE}
Recommends: zenity | kdialog
Maintainer: FabsMuller <fabio.muller@gmx.net>
Homepage: https://github.com/FabsMuller/icmCreate
Description: Interpretable Context Methodology (ICM) Workspace Generator
 Cross-platform Free Pascal application that scaffolds structured working
 directories following the Interpretable Context Methodology (ICM).
 .
 Includes both English (icmCreateEN) and Portuguese (icmCreatePt) editions,
 plus the 'icmcreate' launcher that automatically selects the edition
 matching your system locale.
EOF

cat > "${DEB_ROOT}/DEBIAN/postinst" <<'EOF'
#!/bin/sh
set -e
if command -v update-desktop-database >/dev/null 2>&1; then
  update-desktop-database /usr/share/applications >/dev/null 2>&1 || true
fi
if command -v gtk-update-icon-cache >/dev/null 2>&1; then
  gtk-update-icon-cache -f -t /usr/share/icons/hicolor >/dev/null 2>&1 || true
fi
EOF
chmod 0755 "${DEB_ROOT}/DEBIAN/postinst"

cat > "${DEB_ROOT}/DEBIAN/postrm" <<'EOF'
#!/bin/sh
set -e
if command -v update-desktop-database >/dev/null 2>&1; then
  update-desktop-database /usr/share/applications >/dev/null 2>&1 || true
fi
if command -v gtk-update-icon-cache >/dev/null 2>&1; then
  gtk-update-icon-cache -f -t /usr/share/icons/hicolor >/dev/null 2>&1 || true
fi
EOF
chmod 0755 "${DEB_ROOT}/DEBIAN/postrm"

find "${DEB_ROOT}" -type d -exec chmod 0755 {} +
DEB_OUT="${DIST_DIR}/${PKG_NAME}_${VERSION}_${ARCH}.deb"
dpkg-deb --root-owner-group --build "${DEB_ROOT}" "${DEB_OUT}"
echo "Created DEB package: ${DEB_OUT}"

# =============================================================================
# 2. Build universal Linux .tar.gz bundle
# =============================================================================
TAR_NAME="icmCreate-${VERSION}-linux-x86_64"
TAR_ROOT="${TMP_DIR}/${TAR_NAME}"
mkdir -p "${TAR_ROOT}/bin" \
         "${TAR_ROOT}/share/applications" \
         "${TAR_ROOT}/share/icons"

install -m 0755 "${ROOT_DIR}/bin/icmCreateEN"      "${TAR_ROOT}/bin/icmCreateEN"
install -m 0755 "${ROOT_DIR}/bin/icmCreatePt"      "${TAR_ROOT}/bin/icmCreatePt"
install -m 0755 "${SCRIPT_DIR}/icmcreate"          "${TAR_ROOT}/bin/icmcreate"
install -m 0644 "${SCRIPT_DIR}/icmcreate.desktop"  "${TAR_ROOT}/share/applications/icmcreate.desktop"
install -m 0644 "${ROOT_DIR}/assets/icmCreate.png" "${TAR_ROOT}/share/icons/icmcreate.png"
install -m 0644 "${ROOT_DIR}/assets/icmCreate.svg" "${TAR_ROOT}/share/icons/icmcreate.svg"
install -m 0755 "${SCRIPT_DIR}/install.sh"         "${TAR_ROOT}/install.sh"
install -m 0755 "${SCRIPT_DIR}/uninstall.sh"       "${TAR_ROOT}/uninstall.sh"
install -m 0644 "${ROOT_DIR}/README.md"            "${TAR_ROOT}/README.md"
install -m 0644 "${ROOT_DIR}/LICENSE"              "${TAR_ROOT}/LICENSE"

TAR_OUT="${DIST_DIR}/${TAR_NAME}.tar.gz"
tar --owner=0 --group=0 -C "${TMP_DIR}" -czf "${TAR_OUT}" "${TAR_NAME}"
echo "Created TAR.GZ package: ${TAR_OUT}"
