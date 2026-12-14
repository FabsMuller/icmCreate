#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [[ "${EUID}" -eq 0 ]]; then
  PREFIX="/usr/local"
else
  PREFIX="${HOME}/.local"
fi

BIN_DIR="${PREFIX}/bin"
APP_DIR="${PREFIX}/share/applications"
ICON_PNG_DIR="${PREFIX}/share/icons/hicolor/512x512/apps"
ICON_SVG_DIR="${PREFIX}/share/icons/hicolor/scalable/apps"
DOC_DIR="${PREFIX}/share/doc/icmcreate"

mkdir -p "${BIN_DIR}" "${APP_DIR}" "${ICON_PNG_DIR}" "${ICON_SVG_DIR}" "${DOC_DIR}"

install -m 0755 "${SCRIPT_DIR}/bin/icmCreateEN" "${BIN_DIR}/icmCreateEN"
install -m 0755 "${SCRIPT_DIR}/bin/icmCreatePt" "${BIN_DIR}/icmCreatePt"
install -m 0755 "${SCRIPT_DIR}/bin/icmcreate"   "${BIN_DIR}/icmcreate"

install -m 0644 "${SCRIPT_DIR}/share/applications/icmcreate.desktop" "${APP_DIR}/icmcreate.desktop"
install -m 0644 "${SCRIPT_DIR}/share/icons/icmcreate.png"            "${ICON_PNG_DIR}/icmcreate.png"
install -m 0644 "${SCRIPT_DIR}/share/icons/icmcreate.svg"            "${ICON_SVG_DIR}/icmcreate.svg"
install -m 0644 "${SCRIPT_DIR}/README.md"                            "${DOC_DIR}/README.md"
install -m 0644 "${SCRIPT_DIR}/LICENSE"                              "${DOC_DIR}/LICENSE"

if [[ "${EUID}" -ne 0 ]]; then
  # Point Exec to full path in user-local installs in case ~/.local/bin is not in GUI PATH
  sed -i "s|^Exec=icmcreate$|Exec=${BIN_DIR}/icmcreate|" "${APP_DIR}/icmcreate.desktop"
fi

command -v update-desktop-database >/dev/null 2>&1 && update-desktop-database "${APP_DIR}" >/dev/null 2>&1 || true
command -v gtk-update-icon-cache   >/dev/null 2>&1 && gtk-update-icon-cache -f -t "${PREFIX}/share/icons/hicolor" >/dev/null 2>&1 || true

echo "icmCreate installed successfully to ${PREFIX}"
echo "Run 'icmcreate' (auto-detects language), 'icmCreateEN', or 'icmCreatePt'."
