#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/../.." && pwd)"

mkdir -p "${ROOT_DIR}/dist"

if ! command -v makensis >/dev/null 2>&1; then
  echo "Error: makensis (NSIS) is not installed. Install it with: sudo apt install -y nsis" >&2
  exit 1
fi

cd "${SCRIPT_DIR}"
makensis icmCreate.nsi
echo "Installer created at: ${ROOT_DIR}/dist/icmCreate-1.0.0-win64-setup.exe"
