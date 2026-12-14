#!/usr/bin/env bash
set -euo pipefail

if [[ "${EUID}" -eq 0 ]]; then
  PREFIX="/usr/local"
else
  PREFIX="${HOME}/.local"
fi

rm -f "${PREFIX}/bin/icmCreateEN" \
      "${PREFIX}/bin/icmCreatePt" \
      "${PREFIX}/bin/icmcreate" \
      "${PREFIX}/share/applications/icmcreate.desktop" \
      "${PREFIX}/share/icons/hicolor/512x512/apps/icmcreate.png" \
      "${PREFIX}/share/icons/hicolor/scalable/apps/icmcreate.svg"

rm -rf "${PREFIX}/share/doc/icmcreate"

command -v update-desktop-database >/dev/null 2>&1 && update-desktop-database "${PREFIX}/share/applications" >/dev/null 2>&1 || true
command -v gtk-update-icon-cache   >/dev/null 2>&1 && gtk-update-icon-cache -f -t "${PREFIX}/share/icons/hicolor" >/dev/null 2>&1 || true

echo "icmCreate uninstalled from ${PREFIX}."
